import { DurableObject } from "cloudflare:workers";
import {
  createNexusState, applyNexusAction, applyNexusAbility, applyNexusForfeit, beginNexusRound,
  publicNexusState, NEXUS_FORCES,
} from "./nexus_rules.js";
import {
  NEXUS_FORMATS, createNexusClock, beginRoundClock, beginSuddenConvergence,
  accrueNexusClock, judgeNexusRound, compareNexusTotals, judgeSuddenConvergence,
  suddenConvergenceFirstPlayer, disconnectedActiveLoser,
} from "./nexus_clock.js";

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

  recordEvent(room, type, actor, payload, at = Date.now()) {
    room.events ??= [];
    room.nextEventSequence ??= room.events.length + 1;
    const sequence = room.nextEventSequence++;
    room.events.push({
      schemaVersion: 1,
      eventId: `${room.matchId}:${sequence}`,
      sequence,
      type,
      actor: actor ?? null,
      revision: room.state?.revision ?? 0,
      timestamp: at,
      payload: structuredClone(payload ?? {}),
    });
  }

  async createRoom({ code, token, player, forces, format = "standard_nexus", now = Date.now() }) {
    if (this.load()) throw new Error("ROOM_CODE_TAKEN");
    if (!Array.isArray(forces) || forces.length !== 2 ||
        new Set(forces).size !== 2 || forces.some((force) => !NEXUS_FORCES.includes(force))) {
      throw new Error("INVALID_FORCE_SELECTION");
    }
    if (!NEXUS_FORMATS[format]) throw new Error("INVALID_MATCH_FORMAT");
    const room = {
      protocol: 1, code, matchId: crypto.randomUUID(), status: "waiting",
      format, createdAt: now, expiresAt: now + ROOM_TTL, resultPersisted: false,
      clock: null,
      players: { A: { id: player.id, name: cleanName(player.name) }, B: null },
      tokens: { A: token, B: null }, forces: { A: forces, B: null }, state: null,
      disconnectedAt: { A: null, B: null }, events: [], nextEventSequence: 1,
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
    room.clock = createNexusClock(room.format, room.startedAt);
    this.recordEvent(room, "match_started", null, {
      format: room.format,
      players: { A: { name: room.players.A.name }, B: { name: room.players.B.name } },
      forces: room.forces,
      initialState: publicNexusState(room.state),
    }, room.startedAt);
    beginRoundClock(room.clock, room.startedAt);
    this.save(room);
    await this.scheduleAlarm(room);
    this.broadcast({ type: "state", state: publicNexusState(room.state), clock: room.clock });
    return this.snapshot(room);
  }

  snapshot(room = this.load()) {
    if (!room) return null;
    return {
      protocol: room.protocol,
      roomCode: room.code,
      matchId: room.matchId,
      status: room.state?.status === "finished" ? "finished" : room.status,
      format: room.format,
      clock: room.clock,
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
    // A reconnect restores the same authenticated seat and cancels its grace timer.
    const reconnected = room.disconnectedAt?.[seat] != null;
    if (reconnected) {
      room.disconnectedAt[seat] = null;
      this.recordEvent(room, "player_reconnected", seat, {}, Date.now());
      this.save(room);
      await this.scheduleAlarm(room);
    }
    // Send the returning seat its snapshot before presence broadcasts so the
    // first frame on every fresh socket remains the protocol's state message.
    server.send(JSON.stringify({ type: "state", state: publicNexusState(room.state), clock: room.clock, seat, protocol: 1 }));
    if (reconnected) {
      // Notify existing peers without placing a presence frame ahead of the
      // reconnecting seat's initial state snapshot.
      const encoded = JSON.stringify({ type: "presence", seat, connected: true });
      for (const peer of this.ctx.getWebSockets()) {
        if (peer === server || peer.readyState !== WebSocket.OPEN) continue;
        try { peer.send(encoded); } catch { /* peer disconnected */ }
      }
    }
    return new Response(null, { status: 101, webSocket: client });
  }

  async webSocketClose(socket, code, reason, wasClean) {
    const { seat } = socket.deserializeAttachment() ?? {};
    if (!seat) return;
    const room = this.load();
    if (!room || room.status !== "playing" || room.state?.status === "finished") return;
    // Multiple sockets may belong to one seat; only mark it offline when the
    // final live socket for that seat has closed.
    const anotherLiveSocket = this.ctx.getWebSockets().some((candidate) => {
      if (candidate === socket || candidate.readyState !== WebSocket.OPEN) return false;
      return candidate.deserializeAttachment()?.seat === seat;
    });
    if (anotherLiveSocket) return;
    room.disconnectedAt ??= { A: null, B: null };
    room.disconnectedAt[seat] = Date.now();
    room.updatedAt = Date.now();
    this.recordEvent(room, "player_disconnected", seat, {
      reconnectDeadlineAt: room.disconnectedAt[seat] + NEXUS_FORMATS[room.format].reconnectGraceMs,
    }, room.disconnectedAt[seat]);
    this.save(room);
    await this.scheduleAlarm(room);
    this.broadcast({
      type: "presence",
      seat,
      connected: false,
      reconnectDeadlineAt: room.disconnectedAt[seat] + NEXUS_FORMATS[room.format].reconnectGraceMs,
    });
  }

  async webSocketMessage(socket, message) {
    const { seat } = socket.deserializeAttachment() ?? {};
    try {
      if (!seat || typeof message !== "string" || message.length > 4096) throw new Error("INVALID_MESSAGE");
      const command = JSON.parse(message);
      const room = this.load();
      if (!room || room.status !== "playing" || !room.clock || room.clock.status !== "playing") throw new Error("MATCH_NOT_ACTIVE");
      if (command.protocol !== 1) throw new Error("UNSUPPORTED_PROTOCOL");
      const now = Date.now();
      accrueNexusClock(room.clock, room.state, now);
      if (room.clock.suddenConvergence && room.clock.suddenConvergence.remainingMs <= 0) {
        this.finishSuddenConvergence(room, now);
        this.save(room);
        this.broadcastState(room);
        await this.persistResult(room);
        await this.scheduleAlarm(room);
        return;
      }
      if (room.clock.rounds > 0 && !room.clock.suddenConvergence && room.clock.roundRemainingMs <= 0) {
        this.finishRound(room, now);
        this.save(room);
        this.broadcastState(room);
        if (room.state.status === "finished") await this.persistResult(room);
        await this.scheduleAlarm(room);
        return;
      }
      if (!room.clock.suddenConvergence && room.clock.banksMs[room.state.active] <= 0) {
        this.finishByForfeit(room, room.state.active, "time_forfeit");
        this.save(room);
        this.broadcastState(room);
        await this.persistResult(room);
        await this.scheduleAlarm(room);
        return;
      }
      if (now >= room.clock.actionDeadlineAt) {
        this.applyActionTimeout(room, now);
        this.save(room);
        await this.scheduleAlarm(room);
        this.broadcastState(room);
        return;
      }
      if (!Number.isInteger(command.seq) || command.seq !== room.state.revision) throw new Error("STALE_COMMAND");
      let next;
      if (command.type === "action") {
        if (room.state.active !== seat) throw new Error("NOT_YOUR_TURN");
        next = applyNexusAction(room.state, seat, command.action);
      } else if (command.type === "ability") {
        if (room.state.active !== seat) throw new Error("NOT_YOUR_TURN");
        next = applyNexusAbility(room.state, seat, command.ability);
      } else if (command.type === "surrender") {
        next = structuredClone(room.state);
        next.status = "finished";
        next.winner = seat === "A" ? "B" : "A";
        next.finishReason = "surrender";
        next.revision++;
      } else {
        throw new Error("INVALID_COMMAND");
      }
      room.state = next;
      const eventType = command.type === "action" ? "action" : command.type === "ability" ? "ability" : "surrender";
      this.recordEvent(room, eventType, seat, {
        command: command.type === "action" ? command.action : command.type === "ability" ? command.ability : {},
      }, now);
      if (next.status === "finished") {
        room.status = "finished";
        room.clock.status = "finished";
        this.recordEvent(room, "match_finished", null, {
          winner: room.state.winner, finishReason: room.state.finishReason,
        }, now);
      } else {
        room.clock.actionDeadlineAt = now + 25_000;
      }
      room.updatedAt = now;
      this.save(room);
      if (room.state.status === "finished") await this.persistResult(room);
      this.broadcastState(room);
      await this.scheduleAlarm(room);
    } catch (error) {
      const code = error instanceof Error ? error.message : "INVALID_COMMAND";
      const current = this.load();
      try {
        socket.send(JSON.stringify({
          type: "error",
          code,
          revision: current?.state?.revision ?? null,
        }));
        if (code === "STALE_COMMAND" && current?.state) {
          socket.send(JSON.stringify({
            type: "state",
            state: publicNexusState(current.state),
            clock: current.clock,
            seat,
            protocol: 1,
          }));
        }
      } catch { /* socket closed */ }
    }
  }

  finishByForfeit(room, loser, reason) {
    applyNexusForfeit(room.state, loser, reason);
    room.state.revision++;
    room.status = "finished";
    room.clock.status = "finished";
    this.recordEvent(room, "forfeit", loser, { reason, winner: room.state.winner }, Date.now());
    this.recordEvent(room, "match_finished", null, {
      winner: room.state.winner, finishReason: reason,
    }, Date.now());
  }

  applyActionTimeout(room, now) {
    const loser = room.state.active;
    room.clock.violations[loser]++;
    if (room.clock.violations[loser] >= 3) {
      this.finishByForfeit(room, loser, "action_timeout_forfeit");
      return;
    }
    room.state = applyNexusAction(room.state, loser, { type: "wait" });
    this.recordEvent(room, "action_timeout", loser, { autoAction: { type: "wait" }, violation: room.clock.violations[loser] }, now);
    if (room.state.status === "finished") {
      room.status = "finished";
      room.clock.status = "finished";
      this.recordEvent(room, "match_finished", null, {
        winner: room.state.winner, finishReason: room.state.finishReason ?? "action_timeout",
      }, now);
    } else {
      room.clock.actionDeadlineAt = now + 25_000;
    }
  }

  finishRound(room, now) {
    room.clock.raw.tactical = { ...room.state.roundTactical };
    room.clock.raw.formations = {
      A: room.state.roundFormations.A.length,
      B: room.state.roundFormations.B.length,
    };
    const card = judgeNexusRound(room.clock);
    room.clock.scorecards.push(card);
    this.recordEvent(room, "round_judged", null, { round: room.clock.round, scorecard: card }, now);
    room.clock.totals.A += card.scores.A;
    room.clock.totals.B += card.scores.B;
    if (room.clock.round >= room.clock.rounds) {
      const winner = compareNexusTotals(room.clock.totals, room.clock.scorecards);
      if (winner === "draw" && room.clock.rounds > 1) {
        const lastRoundOpener = room.clock.round % 2 === 0 ? "B" : "A";
        const firstPlayer = suddenConvergenceFirstPlayer(lastRoundOpener);
        room.state = beginNexusRound(room.state, firstPlayer);
        beginSuddenConvergence(room.clock, now);
        this.recordEvent(room, "sudden_convergence_started", null, {
          durationMs: room.clock.suddenConvergence.durationMs, firstPlayer, sameBoard: true,
          state: publicNexusState(room.state),
        }, now);
        return;
      }
      this.finishMatch(room, winner, winner === "draw" ? "judges_draw" : "judges_decision", now);
      return;
    }
    room.clock.round++;
    room.clock.status = "break";
    room.clock.breakRemainingMs = NEXUS_FORMATS[room.format].breakMs;
    room.clock.lastTickAt = now;
    room.clock.actionDeadlineAt = 0;
  }

  finishMatch(room, winner, reason, now = Date.now()) {
    room.state.status = "finished";
    room.state.winner = winner;
    room.state.finishReason = reason;
    room.state.revision++;
    room.status = "finished";
    room.clock.status = "finished";
    this.recordEvent(room, "match_finished", null, { winner, finishReason: reason }, now);
  }

  finishSuddenConvergence(room, now) {
    const result = judgeSuddenConvergence(room.clock);
    room.clock.suddenConvergence.result = result;
    this.recordEvent(room, "sudden_convergence_judged", null, result, now);
    this.finishMatch(room, result.winner,
      result.winner === "draw" ? "sudden_convergence_draw" : "sudden_convergence", now);
  }

  async persistResult(room) {
    if (room.resultPersisted || room.state?.status !== "finished" || !this.env.X12O_DB) return;
    try {
      const winner = room.state.winner ?? "draw";
      const resultFor = (seat) => winner === "draw" ? "draw" : winner === seat ? "win" : "loss";
      const db = this.env.X12O_DB;
      await db.batch([
        db.prepare(
          "INSERT OR IGNORE INTO nexus_matches (id, format, status, player_a, player_b, score_a, score_b, winner, finish_reason, round_count, action_count, scorecards_json, started_at, finished_at) VALUES (?, ?, 'finished', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)"
        ).bind(
          room.matchId, room.format, room.players.A.id, room.players.B.id,
          room.clock?.totals?.A ?? 0, room.clock?.totals?.B ?? 0,
          winner, room.state.finishReason ?? "unknown",
          room.clock?.scorecards?.length ?? 0, room.state.revision,
          JSON.stringify(room.clock?.scorecards ?? []), room.startedAt ?? room.createdAt,
          Date.now(),
        ),
        db.prepare(
          "INSERT OR IGNORE INTO nexus_player_match_stats (player_id, match_id, seat, result, points) VALUES (?, ?, 'A', ?, ?)"
        ).bind(room.players.A.id, room.matchId, resultFor("A"), room.clock?.totals?.A ?? 0),
        db.prepare(
          "INSERT OR IGNORE INTO nexus_player_match_stats (player_id, match_id, seat, result, points) VALUES (?, ?, 'B', ?, ?)"
        ).bind(room.players.B.id, room.matchId, resultFor("B"), room.clock?.totals?.B ?? 0),
      ]);
      const events = room.events ?? [];
      for (let offset = 0; offset < events.length; offset += 40) {
        const chunk = events.slice(offset, offset + 40);
        await db.batch(chunk.map((event) => db.prepare(
          "INSERT OR IGNORE INTO nexus_match_events (match_id, sequence, event_id, schema_version, event_type, actor, state_revision, occurred_at, payload_json) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)"
        ).bind(
          room.matchId, event.sequence, event.eventId, event.schemaVersion,
          event.type, event.actor, event.revision, event.timestamp,
          JSON.stringify(event.payload ?? {}),
        )));
      }
      room.resultPersisted = true;
      this.save(room);
    } catch {
      room.resultPersisted = false;
      this.save(room);
    }
  }

  async scheduleAlarm(room) {
    let at = room.status === "finished" && !room.resultPersisted
      ? Math.min(room.expiresAt, Date.now() + 30_000)
      : room.expiresAt;
    if (room.status === "playing" && room.clock?.status === "playing") {
      const clock = room.clock;
      at = Math.min(at, clock.actionDeadlineAt);
      if (clock.suddenConvergence && !clock.suddenConvergence.result) {
        at = Math.min(at, Date.now() + clock.suddenConvergence.remainingMs);
      } else {
        at = Math.min(at, Date.now() + clock.banksMs[room.state.active]);
        if (clock.rounds > 0) at = Math.min(at, Date.now() + clock.roundRemainingMs);
      }
      const disconnectedAt = room.disconnectedAt?.[room.state.active];
      if (disconnectedAt != null) at = Math.min(at, disconnectedAt + NEXUS_FORMATS[room.format].reconnectGraceMs);
    } else if (room.status === "playing" && room.clock?.status === "break") {
      at = Math.min(at, Date.now() + room.clock.breakRemainingMs);
    }
    await this.ctx.storage.setAlarm(Math.max(Date.now() + 250, at));
  }

  broadcastState(room) {
    this.broadcast({ type: "state", state: publicNexusState(room.state), clock: room.clock });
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
    const room = this.load();
    const now = Date.now();
    if (!room || now >= room.expiresAt) {
      this.ctx.storage.sql.exec("DELETE FROM nexus_room_state WHERE id = 1");
      for (const socket of this.ctx.getWebSockets()) {
        try { socket.close(4000, "NEXUS room expired"); } catch { /* already closed */ }
      }
      return;
    }
    if (room.status === "finished") {
      await this.persistResult(room);
      await this.scheduleAlarm(room);
      return;
    }
    if (room.status === "playing" && room.clock?.status === "break") {
      room.state = beginNexusRound(room.state, room.clock.round % 2 === 0 ? "B" : "A");
      beginRoundClock(room.clock, now);
      this.recordEvent(room, "round_started", null, { round: room.clock.round, state: publicNexusState(room.state) }, now);
      room.status = "playing";
      this.save(room);
      await this.scheduleAlarm(room);
      this.broadcastState(room);
      return;
    }
    if (room.status === "playing" && room.clock?.status === "playing") {
      accrueNexusClock(room.clock, room.state, now);
      const active = room.state.active;
      if (room.clock.suddenConvergence && room.clock.suddenConvergence.remainingMs <= 0) {
        this.finishSuddenConvergence(room, now);
      } else if (room.clock.rounds > 0 && !room.clock.suddenConvergence && room.clock.roundRemainingMs <= 0) {
        this.finishRound(room, now);
      } else if (disconnectedActiveLoser(
        room.disconnectedAt?.[active],
        active,
        now,
        NEXUS_FORMATS[room.format].reconnectGraceMs,
      ) != null) {
        this.finishByForfeit(room, active, "disconnect_forfeit");
      } else if (!room.clock.suddenConvergence && room.clock.banksMs[active] <= 0) {
        this.finishByForfeit(room, active, "time_forfeit");
      } else if (now >= room.clock.actionDeadlineAt) {
        this.applyActionTimeout(room, now);
      }
      this.save(room);
      this.broadcastState(room);
      if (room.state.status === "finished") await this.persistResult(room);
      await this.scheduleAlarm(room);
      return;
    }
    await this.ctx.storage.setAlarm(room.expiresAt);
  }
}
