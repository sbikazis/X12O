import { DurableObject } from "cloudflare:workers";
import {
  createNexusState, applyNexusAction, applyNexusAbility, publicNexusState, NEXUS_FORCES,
} from "./nexus_rules.js";

const ROOM_TTL = 24 * 60 * 60 * 1000;
const cleanName = (value) => typeof value === "string"
  ? value.replace(/[\u0000-\u001f\u007f<>]/g, "").trim().slice(0, 18) || "Player"
  : "Player";

export class NexusRoom extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    this.env = env;
    ctx.blockConcurrencyWhile(async () => {
      ctx.storage.sql.exec(
        "CREATE TABLE IF NOT EXISTS nexus_room_state (id INTEGER PRIMARY KEY CHECK (id = 1), data TEXT NOT NULL)"
      );
    });
  }

  load() {
    const row = this.ctx.storage.sql.exec("SELECT data FROM nexus_room_state WHERE id = 1").toArray()[0];
    if (!row) return null;
    try { return JSON.parse(row.data); } catch { return null; }
  }

  save(value) {
    this.ctx.storage.sql.exec(
      "INSERT INTO nexus_room_state (id, data) VALUES (1, ?) ON CONFLICT(id) DO UPDATE SET data = excluded.data",
      JSON.stringify(value)
    );
  }

  async createRoom({ code, token, player, forces, now = Date.now() }) {
    if (this.load()) throw new Error("ROOM_CODE_TAKEN");
    if (!Array.isArray(forces) || forces.length !== 2 ||
        new Set(forces).size !== 2 || forces.some((force) => !NEXUS_FORCES.includes(force))) {
      throw new Error("INVALID_FORCE_SELECTION");
    }
    const room = {
      protocol: 1, code, status: "waiting", createdAt: now, expiresAt: now + ROOM_TTL,
      players: { A: { id: player.id, name: cleanName(player.name) }, B: null },
      tokens: { A: token, B: null }, forces: { A: forces, B: null }, state: null,
    };
    this.save(room);
    await this.ctx.storage.setAlarm(room.expiresAt);
    return this.snapshot(room);
  }

  async joinRoom({ token, player, forces }) {
    const room = this.load();
    if (!room || Date.now() >= room.expiresAt) throw new Error("ROOM_NOT_FOUND");
    if (room.status !== "waiting" || room.players.B) throw new Error("ROOM_FULL");
    if (!Array.isArray(forces) || forces.length !== 2 ||
        new Set(forces).size !== 2 || forces.some((force) => !NEXUS_FORCES.includes(force))) {
      throw new Error("INVALID_FORCE_SELECTION");
    }
    if (player.id === room.players.A.id) throw new Error("CANNOT_JOIN_OWN_ROOM");
    room.players.B = { id: player.id, name: cleanName(player.name) };
    room.tokens.B = token;
    room.forces.B = forces;
    room.state = createNexusState({
      players: room.players,
      forces: room.forces,
      now: Date.now(),
    });
    room.status = "playing";
    room.startedAt = Date.now();
    this.save(room);
    this.broadcast({ type: "state", state: publicNexusState(room.state) });
    return this.snapshot(room);
  }

  snapshot(room = this.load()) {
    if (!room) return null;
    return {
      protocol: room.protocol,
      roomCode: room.code,
      status: room.state?.status === "finished" ? "finished" : room.status,
      expiresAt: room.expiresAt,
      players: { A: room.players.A?.name ?? null, B: room.players.B?.name ?? null },
      state: room.state ? publicNexusState(room.state) : null,
    };
  }

  async getRoomState() {
    const room = this.load();
    if (!room || Date.now() >= room.expiresAt) return null;
    return this.snapshot(room);
  }

  async fetch(request) {
    if (request.headers.get("Upgrade")?.toLowerCase() !== "websocket") {
      return new Response("WebSocket upgrade required", { status: 426 });
    }
    const room = this.load();
    if (!room || room.status === "waiting" || Date.now() >= room.expiresAt) {
      return new Response("NEXUS room not found or not started", { status: 404 });
    }
    const auth = request.headers.get("Authorization") ?? "";
    const token = auth.startsWith("Bearer ") ? auth.slice(7) : "";
    const seat = token && token === room.tokens.A ? "A" : token && token === room.tokens.B ? "B" : null;
    if (!seat) return new Response("Invalid NEXUS room credential", { status: 401 });
    const pair = new WebSocketPair(), client = pair[0], server = pair[1];
    server.serializeAttachment({ seat });
    this.ctx.acceptWebSocket(server);
    server.send(JSON.stringify({ type: "state", state: publicNexusState(room.state), seat, protocol: 1 }));
    return new Response(null, { status: 101, webSocket: client });
  }

  async webSocketMessage(socket, message) {
    const { seat } = socket.deserializeAttachment() ?? {};
    try {
      if (!seat || typeof message !== "string" || message.length > 4096) throw new Error("INVALID_MESSAGE");
      const command = JSON.parse(message);
      const room = this.load();
      if (!room || room.status !== "playing") throw new Error("MATCH_NOT_ACTIVE");
      if (!Number.isInteger(command.seq) || command.seq !== room.state.revision) throw new Error("STALE_COMMAND");
      if (command.protocol !== 1) throw new Error("UNSUPPORTED_PROTOCOL");
      let next;
      if (command.type === "action") {
        next = applyNexusAction(room.state, seat, command.action);
      } else if (command.type === "ability") {
        next = applyNexusAbility(room.state, seat, command.ability);
      } else if (command.type === "surrender") {
        if (room.state.status !== "playing") throw new Error("MATCH_NOT_ACTIVE");
        next = structuredClone(room.state);
        next.status = "finished";
        next.winner = seat === "A" ? "B" : "A";
        next.finishReason = "surrender";
        next.revision++;
      } else {
        throw new Error("INVALID_COMMAND");
      }
      room.state = next;
      if (next.status === "finished") room.status = "finished";
      room.updatedAt = Date.now();
      this.save(room);
      this.broadcast({ type: "state", state: publicNexusState(next) });
    } catch (error) {
      try {
        socket.send(JSON.stringify({
          type: "error",
          code: error instanceof Error ? error.message : "INVALID_COMMAND",
          revision: this.load()?.state?.revision ?? null,
        }));
      } catch { /* socket closed */ }
    }
  }

  broadcast(message) {
    const encoded = JSON.stringify(message);
    for (const socket of this.ctx.getWebSockets()) {
      if (socket.readyState === WebSocket.OPEN) {
        try { socket.send(encoded); } catch { /* disconnected peer */ }
      }
    }
  }

  async alarm() {
    this.ctx.storage.sql.exec("DELETE FROM nexus_room_state WHERE id = 1");
    for (const socket of this.ctx.getWebSockets()) {
      try { socket.close(4000, "NEXUS room expired"); } catch { /* already closed */ }
    }
  }
}
