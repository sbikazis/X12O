import { DurableObject } from "cloudflare:workers";
import { applyMove, applyAbility, BOARD_CELLS } from "./rules.js";
import { NexusRoom } from "./nexus_room.js";
import { NEXUS_FORCES } from "./nexus_rules.js";
import { NEXUS_FORMATS } from "./nexus_clock.js";
export { NexusRoom };

const CODE_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
const ROOM_LIFETIME_MS = 24 * 60 * 60 * 1000;
const MAX_NAME_LENGTH = 18;
const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, POST, PATCH, DELETE, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type, Authorization",
  "Access-Control-Max-Age": "86400",
};

function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "Content-Type": "application/json; charset=utf-8", ...corsHeaders },
  });
}

function cleanName(value) {
  if (typeof value !== "string") return "Player";
  const name = value.replace(/[\u0000-\u001f\u007f<>]/g, "").trim().slice(0, MAX_NAME_LENGTH);
  return name || "Player";
}

function randomString(length, alphabet) {
  const bytes = new Uint8Array(length);
  crypto.getRandomValues(bytes);
  return Array.from(bytes, (byte) => alphabet[byte % alphabet.length]).join("");
}

function randomToken() {
  const bytes = new Uint8Array(32);
  crypto.getRandomValues(bytes);
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/g, "");
}

function publicState(state) {
  return {
    roomCode: state.code,
    status: state.status,
    mode: state.mode ?? "classic",
    ranked: state.ranked === true,
    players: { x: state.players.x?.name ?? null, o: state.players.o?.name ?? null },
    board: state.board,
    turn: state.turn,
    xScore: state.xScore,
    oScore: state.oScore,
    moves: state.moves,
    totalMoves: state.totalMoves ?? state.moves,
    revision: state.revision,
    lastMove: state.lastMove,
    hotZoneIndex: Math.floor((state.totalMoves ?? state.moves) / 12) % 16,
    hotZoneEpoch: Math.floor((state.totalMoves ?? state.moves) / 12),
    xMomentum: state.xMomentum ?? 0,
    oMomentum: state.oMomentum ?? 0,
    hotZoneClaimedZone: state.hotZoneClaimedZone ?? -1,
    hotZoneClaimedEpoch: state.hotZoneClaimedEpoch ?? -1,
    hotZoneClaimedBy: state.hotZoneClaimedBy ?? null,
    finalClash: state.board.reduce((count, cell, i) => count + (cell === null && !(state.blockedCells ?? []).includes(i) ? 1 : 0), 0) <= 12,
    xEnergy: state.xEnergy ?? 2,
    oEnergy: state.oEnergy ?? 2,
    protectedCells: state.protectedCells ?? [],
    blockedCells: state.blockedCells ?? [],
    doubleMoveFor: state.doubleMoveFor ?? null,
    scannerPenaltyPlayers: state.scannerPenaltyPlayers ?? [],
    scannerHints: state.scannerHints ?? [],
    lastMoveBasePoints: state.lastMoveBasePoints ?? 0,
    lastMoveBonusPoints: state.lastMoveBonusPoints ?? 0,
    lastMoveEvents: state.lastMoveEvents ?? [],
    winner: state.status === "finished"
      ? state.xScore === state.oScore ? "draw" : state.xScore > state.oScore ? "x" : "o"
      : null,
    expiresAt: state.expiresAt,
  };
}

function validCode(code) {
  return /^[A-HJ-NP-Z2-9]{8}$/.test(code);
}

export class MatchRoom extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    this.env = env;
    ctx.blockConcurrencyWhile(async () => {
      this.ctx.storage.sql.exec(
        "CREATE TABLE IF NOT EXISTS room_state (id INTEGER PRIMARY KEY CHECK (id = 1), data TEXT NOT NULL)"
      );
    });
  }

  loadState() {
    const rows = this.ctx.storage.sql.exec("SELECT data FROM room_state WHERE id = 1").toArray();
    if (!rows.length) return null;
    try { return JSON.parse(rows[0].data); } catch { return null; }
  }

  saveState(state) {
    this.ctx.storage.sql.exec(
      "INSERT INTO room_state (id, data) VALUES (1, ?) ON CONFLICT(id) DO UPDATE SET data = excluded.data",
      JSON.stringify(state)
    );
  }

  async createRoom({ code, hostToken, hostName, hostPlayerId, mode, ranked = false, now }) {
    if (this.loadState()) throw new Error("ROOM_CODE_TAKEN");
    const state = {
      version: 1,
      code,
      mode: mode === "dominion" ? "dominion" : "classic",
      ranked: ranked === true,
      createdAt: now,
      startedAt: null,
      matchId: crypto.randomUUID(),
      expiresAt: now + ROOM_LIFETIME_MS,
      status: "waiting",
      players: { x: { name: cleanName(hostName), id: hostPlayerId ?? null }, o: null },
      tokens: { x: hostToken, o: null },
      board: Array(BOARD_CELLS).fill(null),
      turn: "x",
      xScore: 0,
      oScore: 0,
      moves: 0,
      totalMoves: 0,
      revision: 0,
      lastMove: null,
      xMomentum: 0,
      oMomentum: 0,
      hotZoneClaimedZone: -1,
      hotZoneClaimedEpoch: -1,
      hotZoneClaimedBy: null,
      lastMoveBasePoints: 0,
      lastMoveBonusPoints: 0,
      lastMoveEvents: [],
      xEnergy: 2,
      oEnergy: 2,
      protectedCells: [],
      blockedCells: [],
      doubleMoveFor: null,
      scannerPenaltyPlayers: [],
      scannerHints: [],
    };
    this.saveState(state);
    await this.ctx.storage.setAlarm(state.expiresAt);
    return publicState(state);
  }

  async joinRoom({ guestToken, guestName, guestPlayerId }) {
    const state = this.loadState();
    if (!state || Date.now() >= state.expiresAt) throw new Error("ROOM_NOT_FOUND");
    if (state.status !== "waiting" || state.players.o) throw new Error("ROOM_FULL");
    state.players.o = { name: cleanName(guestName), id: guestPlayerId ?? null };
    state.tokens.o = guestToken;
    state.startedAt = Date.now();
    state.status = "playing";
    this.saveState(state);
    this.broadcast({ type: "state", state: publicState(state) });
    return publicState(state);
  }

  async getRoomState() {
    const state = this.loadState();
    if (!state || Date.now() >= state.expiresAt) return null;
    return publicState(state);
  }

  async fetch(request) {
    if (request.headers.get("Upgrade")?.toLowerCase() !== "websocket") {
      return new Response("WebSocket upgrade required", { status: 426 });
    }

    const state = this.loadState();
    if (!state || Date.now() >= state.expiresAt) {
      return new Response("Room not found or expired", { status: 404 });
    }
    const authorization = request.headers.get("Authorization") ?? "";
    const token = authorization.startsWith("Bearer ") ? authorization.slice(7) : "";
    const seat = token && token === state.tokens.x ? "x"
      : token && token === state.tokens.o ? "o" : null;
    if (!seat) return new Response("Invalid room credential", { status: 401 });

    const pair = new WebSocketPair();
    const client = pair[0];
    const server = pair[1];
    server.serializeAttachment({ seat });
    this.ctx.acceptWebSocket(server);
    server.send(JSON.stringify({ type: "state", state: publicState(state), seat }));
    return new Response(null, { status: 101, webSocket: client });
  }

  async webSocketMessage(socket, message) {
    const attachment = socket.deserializeAttachment();
    const seat = attachment?.seat;
    try {
      if (!seat || typeof message !== "string" || message.length > 1024) {
        throw new Error("INVALID_MESSAGE");
      }
      const command = JSON.parse(message);
      if (!Number.isInteger(command.seq) || !["place", "ability"].includes(command.type) ||
          (command.type === "place" && !Number.isInteger(command.cell)) ||
          (command.type === "ability" && typeof command.ability !== "string")) throw new Error("INVALID_COMMAND");

      const state = this.loadState();
      if (!state || Date.now() >= state.expiresAt) throw new Error("ROOM_EXPIRED");
      if (command.seq !== state.revision) throw new Error("STALE_COMMAND");
      const next = command.type === "place"
        ? applyMove(state, seat, command.cell)
        : applyAbility(state, seat, command.ability, command.target ?? null);
      if (next.status === "finished" && state.status !== "finished") await recordCompletedMatch(this.env, next);
      this.saveState(next);
      this.broadcast({ type: "state", state: publicState(next) });
    } catch (error) {
      socket.send(JSON.stringify({
        type: "error",
        message: error instanceof Error ? error.message : "INVALID_COMMAND",
      }));
    }
  }

  webSocketClose(socket, code, reason) {
    // Reconnection is allowed; a disconnect does not forfeit a seat.
    if (code >= 1000 && code < 5000 && ![1004, 1005, 1006, 1015].includes(code)) {
      try { socket.close(code, reason); } catch { /* already closed */ }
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
    this.ctx.storage.sql.exec("DELETE FROM room_state WHERE id = 1");
    for (const socket of this.ctx.getWebSockets()) {
      try { socket.close(4000, "Room expired"); } catch { /* already closed */ }
    }
  }
}


export class MatchmakingQueue extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    this.env = env;
    ctx.blockConcurrencyWhile(async () => {
      ctx.storage.sql.exec("CREATE TABLE IF NOT EXISTS queue_tickets (ticket TEXT PRIMARY KEY, name TEXT NOT NULL, mode TEXT NOT NULL, status TEXT NOT NULL, payload TEXT, created_at INTEGER NOT NULL, player_id TEXT)");
      try { ctx.storage.sql.exec("ALTER TABLE queue_tickets ADD COLUMN player_id TEXT"); } catch { /* already present */ }
    });
  }

  _ticket(ticket) {
    const rows = this.ctx.storage.sql.exec("SELECT ticket, name, mode, status, payload, created_at, player_id FROM queue_tickets WHERE ticket = ? LIMIT 1", ticket).toArray();
    return rows[0] ?? null;
  }

  async enqueue({ name, mode, playerId }) {
    const ticket = randomToken();
    const normalizedMode = mode === "dominion" ? "dominion" : "classic";
    const safeName = cleanName(name);
    const cutoff = Date.now() - 120000;
    const ownWaiting = this.ctx.storage.sql.exec(
      "SELECT ticket FROM queue_tickets WHERE status = 'waiting' AND player_id = ? AND created_at > ? ORDER BY created_at DESC LIMIT 1",
      playerId, cutoff
    ).toArray()[0];
    if (ownWaiting) return { status: "waiting", ticket: ownWaiting.ticket };
    const waiting = this.ctx.storage.sql.exec(
      "SELECT ticket, name, player_id FROM queue_tickets WHERE status = 'waiting' AND mode = ? AND player_id IS NOT NULL AND player_id <> ? AND created_at > ? ORDER BY created_at ASC LIMIT 1",
      normalizedMode, playerId, cutoff
    ).toArray()[0];

    if (!waiting) {
      this.ctx.storage.sql.exec(
        "INSERT INTO queue_tickets (ticket, name, mode, status, payload, created_at, player_id) VALUES (?, ?, ?, 'waiting', NULL, ?, ?)",
        ticket, safeName, normalizedMode, Date.now(), playerId
      );
      return { status: "waiting", ticket };
    }

    const roomCode = randomString(8, CODE_ALPHABET);
    const tokenX = randomToken();
    const tokenO = randomToken();
    const room = this.env.MATCH_ROOMS.getByName(roomCode);
    await room.createRoom({ code: roomCode, hostToken: tokenX, hostName: waiting.name, hostPlayerId: waiting.player_id, mode: normalizedMode, ranked: true, now: Date.now() });
    const state = await room.joinRoom({ guestToken: tokenO, guestName: safeName, guestPlayerId: playerId });
    const inviteUrl = "https://x12o-match.pubget.workers.dev/invite/" + roomCode;
    const xPayload = JSON.stringify({ roomCode, seat: "x", token: tokenX, inviteUrl, state });
    const oPayload = JSON.stringify({ roomCode, seat: "o", token: tokenO, inviteUrl, state });
    this.ctx.storage.sql.exec("UPDATE queue_tickets SET status = 'matched', payload = ? WHERE ticket = ?", xPayload, waiting.ticket);
    this.ctx.storage.sql.exec(
      "INSERT INTO queue_tickets (ticket, name, mode, status, payload, created_at, player_id) VALUES (?, ?, ?, 'matched', ?, ?, ?)",
      ticket, safeName, normalizedMode, oPayload, Date.now(), playerId
    );
    return { status: "matched", ticket, session: JSON.parse(oPayload) };
  }

  async poll(ticket, playerId) {
    const row = this._ticket(ticket);
    if (!row || row.player_id !== playerId) return { status: "not_found" };
    return { status: row.status, ticket, session: row.payload ? JSON.parse(row.payload) : null };
  }

  async cancel(ticket, playerId) {
    this.ctx.storage.sql.exec("DELETE FROM queue_tickets WHERE ticket = ? AND player_id = ? AND status = 'waiting'", ticket, playerId);
    return { cancelled: true };
  }

  async enqueueNexus({ name, playerId, forces, format }) {
    if (!Array.isArray(forces) || forces.length !== 2 ||
        new Set(forces).size !== 2 || forces.some((force) => !NEXUS_FORCES.includes(force))) {
      throw new Error("INVALID_FORCE_SELECTION");
    }
    if (!NEXUS_FORMATS[format]) throw new Error("INVALID_MATCH_FORMAT");
    const mode = "nexus:" + format;
    const safeName = cleanName(name);
    const now = Date.now();
    const cutoff = now - 120_000;
    const ownWaiting = this.ctx.storage.sql.exec(
      "SELECT ticket FROM queue_tickets WHERE status = 'waiting' AND mode = ? AND player_id = ? AND created_at > ? ORDER BY created_at DESC LIMIT 1",
      mode, playerId, cutoff,
    ).toArray()[0];
    if (ownWaiting) return { status: "waiting", ticket: ownWaiting.ticket };

    const waiting = this.ctx.storage.sql.exec(
      "SELECT ticket, name, payload, player_id FROM queue_tickets WHERE status = 'waiting' AND mode = ? AND player_id IS NOT NULL AND player_id <> ? AND created_at > ? ORDER BY created_at ASC LIMIT 1",
      mode, playerId, cutoff,
    ).toArray()[0];

    const ticket = randomToken();
    if (!waiting) {
      this.ctx.storage.sql.exec(
        "INSERT INTO queue_tickets (ticket, name, mode, status, payload, created_at, player_id) VALUES (?, ?, ?, 'waiting', ?, ?, ?)",
        ticket, safeName, mode, JSON.stringify({ forces, format }), now, playerId,
      );
      return { status: "waiting", ticket };
    }

    let waitingConfig;
    try { waitingConfig = JSON.parse(waiting.payload ?? "{}"); }
    catch { throw new Error("QUEUE_TICKET_INVALID"); }
    if (!Array.isArray(waitingConfig.forces) || waitingConfig.forces.length !== 2 ||
        !NEXUS_FORMATS[waitingConfig.format]) {
      this.ctx.storage.sql.exec("DELETE FROM queue_tickets WHERE ticket = ?", waiting.ticket);
      throw new Error("QUEUE_TICKET_INVALID");
    }

    const roomCode = randomString(8, CODE_ALPHABET);
    const tokenA = randomToken();
    const tokenB = randomToken();
    const room = this.env.NEXUS_ROOMS.getByName(roomCode);
    try {
      await room.createRoom({
        code: roomCode,
        token: tokenA,
        player: { id: waiting.player_id, name: waiting.name },
        forces: waitingConfig.forces,
        format: waitingConfig.format,
        now,
      });
      const state = await room.joinRoom({
        token: tokenB,
        player: { id: playerId, name: safeName },
        forces,
      });
      const inviteUrl = "https://x12o-match.pubget.workers.dev/v2/nexus/rooms/" + roomCode;
      const matchState = { ...state.state, format: state.format };
      const hostSession = {
        protocol: 1, roomCode, matchId: state.matchId, seat: "A",
        token: tokenA, inviteUrl, format: state.format, state: matchState,
      };
      const guestSession = {
        protocol: 1, roomCode, matchId: state.matchId, seat: "B",
        token: tokenB, inviteUrl, format: state.format, state: matchState,
      };
      this.ctx.storage.sql.exec(
        "UPDATE queue_tickets SET status = 'matched', payload = ? WHERE ticket = ?",
        JSON.stringify(hostSession), waiting.ticket,
      );
      this.ctx.storage.sql.exec(
        "INSERT INTO queue_tickets (ticket, name, mode, status, payload, created_at, player_id) VALUES (?, ?, ?, 'matched', ?, ?, ?)",
        ticket, safeName, mode, JSON.stringify(guestSession), now, playerId,
      );
      return { status: "matched", ticket, session: guestSession };
    } catch (error) {
      this.ctx.storage.sql.exec("DELETE FROM queue_tickets WHERE ticket = ?", waiting.ticket);
      throw error;
    }
  }
}


async function hashToken(token) {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(token));
  return Array.from(new Uint8Array(digest), (byte) => byte.toString(16).padStart(2, "0")).join("");
}

async function authenticatedPlayer(request, env) {
  const token = request.headers.get("Authorization")?.replace(/^Bearer\s+/i, "");
  if (!token || !env.X12O_DB) return null;
  const tokenHash = await hashToken(token);
  return env.X12O_DB.prepare(
    "SELECT p.id, p.display_name, p.title, p.bio, p.country, p.region, p.avatar_key, p.rating, p.xp, p.level, p.wins, p.losses, p.draws, p.matches_played FROM players p JOIN player_credentials c ON c.player_id = p.id WHERE c.token_hash = ? LIMIT 1"
  ).bind(tokenHash).first();
}

function profileJson(player) {
  return {
    id: player.id, name: player.display_name, title: player.title, bio: player.bio,
    country: player.country, region: player.region, avatarKey: player.avatar_key,
    rating: player.rating, xp: player.xp, level: player.level,
    wins: player.wins, losses: player.losses, draws: player.draws,
    matchesPlayed: player.matches_played,
  };
}

async function recordCompletedMatch(env, state) {
  if (state.ranked !== true || !env.X12O_DB || !state.players?.x?.id || !state.players?.o?.id || !state.matchId) return;
  const db = env.X12O_DB;
  const existing = await db.prepare("SELECT id FROM matches WHERE id = ? LIMIT 1").bind(state.matchId).first();
  if (existing) return;
  const [playerX, playerO] = await Promise.all([
    db.prepare("SELECT id, rating, xp FROM players WHERE id = ?").bind(state.players.x.id).first(),
    db.prepare("SELECT id, rating, xp FROM players WHERE id = ?").bind(state.players.o.id).first(),
  ]);
  if (!playerX || !playerO) throw new Error("PLAYER_RECORD_NOT_FOUND");
  const winner = state.xScore === state.oScore ? "draw" : state.xScore > state.oScore ? "x" : "o";
  const actualX = winner === "draw" ? 0.5 : winner === "x" ? 1 : 0;
  const expectedX = 1 / (1 + Math.pow(10, (playerO.rating - playerX.rating) / 400));
  const deltaX = Math.round(32 * (actualX - expectedX));
  const ratingX = Math.max(100, playerX.rating + deltaX);
  const ratingO = Math.max(100, playerO.rating - deltaX);
  const resultX = winner === "draw" ? "draw" : winner === "x" ? "win" : "loss";
  const resultO = winner === "draw" ? "draw" : winner === "o" ? "win" : "loss";
  const xpX = (resultX === "win" ? 60 : resultX === "draw" ? 35 : 20) + Math.min(20, state.xScore) * 2;
  const xpO = (resultO === "win" ? 60 : resultO === "draw" ? 35 : 20) + Math.min(20, state.oScore) * 2;
  const now = Date.now();
  await db.batch([
    db.prepare("INSERT INTO matches (id, mode, status, player_x, player_o, score_x, score_o, winner, move_count, started_at, finished_at) VALUES (?, ?, 'finished', ?, ?, ?, ?, ?, ?, ?, ?)").bind(
      state.matchId, state.mode ?? "classic", playerX.id, playerO.id, state.xScore, state.oScore, winner, state.moves, state.startedAt ?? state.createdAt ?? now, now
    ),
    db.prepare("INSERT INTO player_match_stats (player_id, match_id, seat, result, rating_before, rating_after, xp_earned) VALUES (?, ?, 'x', ?, ?, ?, ?)").bind(playerX.id, state.matchId, resultX, playerX.rating, ratingX, xpX),
    db.prepare("INSERT INTO player_match_stats (player_id, match_id, seat, result, rating_before, rating_after, xp_earned) VALUES (?, ?, 'o', ?, ?, ?, ?)").bind(playerO.id, state.matchId, resultO, playerO.rating, ratingO, xpO),
    db.prepare("UPDATE players SET rating = ?, xp = xp + ?, level = CAST((xp + ?) / 100 AS INTEGER) + 1, wins = wins + ?, losses = losses + ?, draws = draws + ?, matches_played = matches_played + 1, updated_at = ? WHERE id = ?").bind(ratingX, xpX, xpX, resultX === "win" ? 1 : 0, resultX === "loss" ? 1 : 0, resultX === "draw" ? 1 : 0, now, playerX.id),
    db.prepare("UPDATE players SET rating = ?, xp = xp + ?, level = CAST((xp + ?) / 100 AS INTEGER) + 1, wins = wins + ?, losses = losses + ?, draws = draws + ?, matches_played = matches_played + 1, updated_at = ? WHERE id = ?").bind(ratingO, xpO, xpO, resultO === "win" ? 1 : 0, resultO === "loss" ? 1 : 0, resultO === "draw" ? 1 : 0, now, playerO.id),
  ]);
}

export default {
  async fetch(request, env) {
    if (request.method === "OPTIONS") return new Response(null, { status: 204, headers: corsHeaders });
    const url = new URL(request.url);
    const path = url.pathname.replace(/\/$/, "") || "/";


    // Readiness probe for the separately versioned NEXUS protocol.
    if (path === "/v2/nexus/health" && request.method === "GET") {
      let historyTablesReady = false;
      try {
        const tables = await env.X12O_DB.prepare(
          "SELECT COUNT(*) AS count FROM sqlite_master WHERE type = 'table' AND name IN (?, ?, ?)"
        ).bind("nexus_matches", "nexus_player_match_stats", "nexus_match_events").first();
        historyTablesReady = Number(tables?.count ?? 0) === 3;
      } catch { /* report degraded readiness below */ }
      const checks = {
        durableObjectBinding: Boolean(env.NEXUS_ROOMS),
        databaseBinding: Boolean(env.X12O_DB),
        historyTables: historyTablesReady,
      };
      const ready = Object.values(checks).every(Boolean);
      return json({
        service: "X12O NEXUS",
        protocol: 1,
        status: ready ? "ok" : "degraded",
        checks,
      }, ready ? 200 : 503);
    }

    // Versioned NEXUS endpoints are isolated from the legacy 12x12 room protocol.
    if (path === "/v2/nexus/rooms" && request.method === "POST") {
      let body;
      try { body = await request.json(); } catch { return json({ error: "INVALID_JSON" }, 400); }
      const player = await authenticatedPlayer(request, env);
      if (!player) return json({ error: "UNAUTHORIZED" }, 401);
      if (!Array.isArray(body?.forces) || body.forces.length !== 2) return json({ error: "INVALID_FORCE_SELECTION" }, 400);
      const format = body.format ?? "standard_nexus";
      if (!NEXUS_FORMATS[format]) return json({ error: "INVALID_MATCH_FORMAT" }, 400);
      for (let attempt = 0; attempt < 8; attempt++) {
        const code = randomString(8, CODE_ALPHABET), token = randomToken();
        try {
          const state = await env.NEXUS_ROOMS.getByName(code).createRoom({
            code, token, player: { id: player.id, name: player.display_name },
            forces: body.forces, format, now: Date.now(),
          });
          return json({ protocol: 1, roomCode: code, matchId: state.matchId, seat: "A", token,
            inviteUrl: new URL("/v2/nexus/rooms/" + code, url.origin).toString(), state }, 201);
        } catch (error) {
          if (error instanceof Error && error.message === "ROOM_CODE_TAKEN") continue;
          return json({ error: error instanceof Error ? error.message : "ROOM_CREATION_FAILED" }, 400);
        }
      }
      return json({ error: "ROOM_CREATION_FAILED" }, 503);
    }

    const nexusJoin = path.match(/^\/v2\/nexus\/rooms\/([A-HJ-NP-Z2-9]{8})\/join$/);
    if (nexusJoin && request.method === "POST") {
      let body;
      try { body = await request.json(); } catch { return json({ error: "INVALID_JSON" }, 400); }
      const player = await authenticatedPlayer(request, env);
      if (!player) return json({ error: "UNAUTHORIZED" }, 401);
      if (!Array.isArray(body?.forces) || body.forces.length !== 2) return json({ error: "INVALID_FORCE_SELECTION" }, 400);
      const token = randomToken();
      try {
        const state = await env.NEXUS_ROOMS.getByName(nexusJoin[1]).joinRoom({
          token, player: { id: player.id, name: player.display_name }, forces: body.forces,
        });
        return json({ protocol: 1, roomCode: nexusJoin[1], matchId: state.matchId, seat: "B", token, state });
      } catch (error) {
        const message = error instanceof Error ? error.message : "ROOM_JOIN_FAILED";
        return json({ error: message }, message === "ROOM_NOT_FOUND" ? 404 : 409);
      }
    }

    const nexusRoom = path.match(/^\/v2\/nexus\/rooms\/([A-HJ-NP-Z2-9]{8})$/);
    if (nexusRoom && request.method === "GET") {
      const state = await env.NEXUS_ROOMS.getByName(nexusRoom[1]).getRoomState();
      return state ? json({ state }) : json({ error: "ROOM_NOT_FOUND" }, 404);
    }

    const nexusConnect = path.match(/^\/v2\/nexus\/rooms\/([A-HJ-NP-Z2-9]{8})\/connect$/);
    if (nexusConnect && request.method === "GET") {
      if (request.headers.get("Upgrade")?.toLowerCase() !== "websocket") return json({ error: "WEBSOCKET_REQUIRED" }, 426);
      return env.NEXUS_ROOMS.getByName(nexusConnect[1]).fetch(request);
    }

    const nexusReplay = path.match(/^\/v2\/nexus\/matches\/([0-9a-f-]{36})\/replay$/i);
    if (nexusReplay && request.method === "GET") {
      const player = await authenticatedPlayer(request, env);
      if (!player) return json({ error: "UNAUTHORIZED" }, 401);
      if (!env.X12O_DB) return json({ error: "DATABASE_UNAVAILABLE" }, 503);
      const match = await env.X12O_DB.prepare(
        "SELECT m.id, m.format, m.player_a, m.player_b, m.score_a, m.score_b, m.winner, m.finish_reason, m.round_count, m.action_count, m.started_at, m.finished_at, pa.display_name AS player_a_name, pb.display_name AS player_b_name FROM nexus_matches m JOIN players pa ON pa.id = m.player_a JOIN players pb ON pb.id = m.player_b WHERE m.id = ? LIMIT 1"
      ).bind(nexusReplay[1]).first();
      if (!match) return json({ error: "MATCH_NOT_FOUND" }, 404);
      if (match.player_a !== player.id && match.player_b !== player.id) {
        return json({ error: "FORBIDDEN" }, 403);
      }
      const stored = await env.X12O_DB.prepare(
        "SELECT sequence, event_id, schema_version, event_type, actor, state_revision, occurred_at, payload_json FROM nexus_match_events WHERE match_id = ? ORDER BY sequence ASC LIMIT 1000"
      ).bind(match.id).all();
      const events = (stored.results ?? []).map((event) => ({
        sequence: event.sequence,
        eventId: event.event_id,
        schemaVersion: event.schema_version,
        type: event.event_type,
        actor: event.actor,
        revision: event.state_revision,
        timestamp: event.occurred_at,
        payload: (() => {
          try { return JSON.parse(event.payload_json); } catch { return {}; }
        })(),
      }));
      if (events.length === 0) return json({ error: "REPLAY_NOT_AVAILABLE" }, 404);
      return json({
        replayVersion: 1,
        match: {
          id: match.id, format: match.format,
          players: { A: match.player_a_name, B: match.player_b_name },
          scores: { A: match.score_a, B: match.score_b },
          winner: match.winner, finishReason: match.finish_reason,
          roundCount: match.round_count, eventCount: events.length,
          startedAt: match.started_at, finishedAt: match.finished_at,
        },
        events,
      });
    }

    if (path === "/v1/players" && request.method === "POST") {
      if (!env.X12O_DB) return json({ error: "DATABASE_UNAVAILABLE" }, 503);
      let body;
      try { body = await request.json(); } catch { return json({ error: "INVALID_JSON" }, 400); }
      const name = cleanName(body?.name);
      const playerId = crypto.randomUUID();
      const token = randomToken();
      const now = Date.now();
      try {
        await env.X12O_DB.batch([
          env.X12O_DB.prepare("INSERT INTO players (id, display_name, title, bio, country, region, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?)").bind(
            playerId, name, String(body?.title ?? "Rising Rival").slice(0, 22),
            String(body?.bio ?? "").slice(0, 90), String(body?.country ?? "").slice(0, 40),
            String(body?.region ?? "").slice(0, 50), now, now
          ),
          env.X12O_DB.prepare("INSERT INTO player_credentials (player_id, token_hash, created_at) VALUES (?, ?, ?)").bind(playerId, await hashToken(token), now),
        ]);
        const player = await env.X12O_DB.prepare("SELECT * FROM players WHERE id = ?").bind(playerId).first();
        return json({ player: profileJson(player), token }, 201);
      } catch {
        return json({ error: "PLAYER_CREATION_FAILED" }, 500);
      }
    }

    if (path === "/v1/players/me" && request.method === "GET") {
      const player = await authenticatedPlayer(request, env);
      return player ? json({ player: profileJson(player) }) : json({ error: "UNAUTHORIZED" }, 401);
    }

    if (path === "/v1/players/me" && request.method === "PATCH") {
      let body;
      try { body = await request.json(); } catch { return json({ error: "INVALID_JSON" }, 400); }
      const player = await authenticatedPlayer(request, env);
      if (!player) return json({ error: "UNAUTHORIZED" }, 401);
      const name = cleanName(body?.name ?? player.display_name);
      const title = String(body?.title ?? player.title).slice(0, 22);
      const bio = String(body?.bio ?? player.bio).slice(0, 90);
      const country = String(body?.country ?? player.country).slice(0, 40);
      const region = String(body?.region ?? player.region).slice(0, 50);
      await env.X12O_DB.prepare("UPDATE players SET display_name = ?, title = ?, bio = ?, country = ?, region = ?, updated_at = ? WHERE id = ?")
        .bind(name, title, bio, country, region, Date.now(), player.id).run();
      const updated = await env.X12O_DB.prepare("SELECT * FROM players WHERE id = ?").bind(player.id).first();
      return json({ player: profileJson(updated) });
    }

    if (path === "/v1/players/search" && request.method === "GET") {
      if (!env.X12O_DB) return json({ error: "DATABASE_UNAVAILABLE" }, 503);
      const player = await authenticatedPlayer(request, env);
      if (!player) return json({ error: "UNAUTHORIZED" }, 401);
      const query = String(url.searchParams.get("q") ?? "").trim().replace(/[\\%_]/g, "").slice(0, 24);
      if (query.length < 2) return json({ players: [] });
      const result = await env.X12O_DB.prepare(
        "SELECT p.id, p.display_name AS name, p.title, p.country, p.region, p.rating, p.level, CASE WHEN f.status IS NOT NULL THEN f.status WHEN r.status IS NOT NULL THEN CASE WHEN r.status = 'pending' THEN 'incoming' ELSE r.status END ELSE 'none' END AS friendship_status FROM players p LEFT JOIN friendships f ON f.requester_id = ? AND f.addressee_id = p.id LEFT JOIN friendships r ON r.requester_id = p.id AND r.addressee_id = ? WHERE p.id <> ? AND lower(p.display_name) LIKE lower(?) ORDER BY p.rating DESC LIMIT 20"
      ).bind(player.id, player.id, player.id, "%" + query + "%").all();
      return json({ players: result.results ?? [] });
    }

    if (path === "/v1/friends" && request.method === "GET") {
      if (!env.X12O_DB) return json({ error: "DATABASE_UNAVAILABLE" }, 503);
      const player = await authenticatedPlayer(request, env);
      if (!player) return json({ error: "UNAUTHORIZED" }, 401);
      const [outgoing, incoming, accepted] = await Promise.all([
        env.X12O_DB.prepare(
          "SELECT p.id, p.display_name AS name, p.title, p.country, p.region, p.rating, p.level, f.status, 'outgoing' AS direction, f.created_at FROM friendships f JOIN players p ON p.id = f.addressee_id WHERE f.requester_id = ? AND f.status = 'pending' ORDER BY f.created_at DESC LIMIT 50"
        ).bind(player.id).all(),
        env.X12O_DB.prepare(
          "SELECT p.id, p.display_name AS name, p.title, p.country, p.region, p.rating, p.level, f.status, 'incoming' AS direction, f.created_at FROM friendships f JOIN players p ON p.id = f.requester_id WHERE f.addressee_id = ? AND f.status = 'pending' ORDER BY f.created_at DESC LIMIT 50"
        ).bind(player.id).all(),
        env.X12O_DB.prepare(
          "SELECT p.id, p.display_name AS name, p.title, p.country, p.region, p.rating, p.level, 'accepted' AS status, 'friend' AS direction, f.created_at FROM friendships f JOIN players p ON p.id = CASE WHEN f.requester_id = ? THEN f.addressee_id ELSE f.requester_id END WHERE (f.requester_id = ? OR f.addressee_id = ?) AND f.status = 'accepted' ORDER BY f.created_at DESC LIMIT 100"
        ).bind(player.id, player.id, player.id).all(),
      ]);
      const friends = [...(outgoing.results ?? []), ...(incoming.results ?? []), ...(accepted.results ?? [])]
        .sort((a, b) => b.created_at - a.created_at);
      return json({ friends });
    }

    if (path === "/v1/friends/requests" && request.method === "POST") {
      if (!env.X12O_DB) return json({ error: "DATABASE_UNAVAILABLE" }, 503);
      const player = await authenticatedPlayer(request, env);
      if (!player) return json({ error: "UNAUTHORIZED" }, 401);
      let body;
      try { body = await request.json(); } catch { return json({ error: "INVALID_JSON" }, 400); }
      const targetId = String(body?.playerId ?? "");
      if (!targetId || targetId === player.id) return json({ error: "INVALID_TARGET" }, 400);
      const target = await env.X12O_DB.prepare("SELECT id FROM players WHERE id = ?").bind(targetId).first();
      if (!target) return json({ error: "PLAYER_NOT_FOUND" }, 404);
      const [forward, reverse] = await Promise.all([
        env.X12O_DB.prepare("SELECT status FROM friendships WHERE requester_id = ? AND addressee_id = ?").bind(player.id, targetId).first(),
        env.X12O_DB.prepare("SELECT status FROM friendships WHERE requester_id = ? AND addressee_id = ?").bind(targetId, player.id).first(),
      ]);
      if (forward?.status === "accepted" || reverse?.status === "accepted") return json({ error: "ALREADY_FRIENDS" }, 409);
      if (forward?.status === "blocked" || reverse?.status === "blocked") return json({ error: "REQUEST_NOT_ALLOWED" }, 403);
      if (forward?.status === "pending") return json({ error: "REQUEST_ALREADY_SENT" }, 409);
      if (reverse?.status === "pending") {
        await env.X12O_DB.prepare("UPDATE friendships SET status = 'accepted', updated_at = ? WHERE requester_id = ? AND addressee_id = ?")
          .bind(Date.now(), targetId, player.id).run();
        return json({ status: "accepted", playerId: targetId });
      }
      const now = Date.now();
      await env.X12O_DB.prepare("INSERT INTO friendships (requester_id, addressee_id, status, created_at, updated_at) VALUES (?, ?, 'pending', ?, ?)")
        .bind(player.id, targetId, now, now).run();
      return json({ status: "pending", playerId: targetId }, 201);
    }

    const friendAction = path.match(/^\/v1\/friends\/requests\/([a-f0-9-]+)$/i);
    if (friendAction && request.method === "PATCH") {
      const player = await authenticatedPlayer(request, env);
      if (!player) return json({ error: "UNAUTHORIZED" }, 401);
      let body;
      try { body = await request.json(); } catch { return json({ error: "INVALID_JSON" }, 400); }
      const requesterId = friendAction[1];
      const action = body?.action;
      if (!["accept", "decline"].includes(action)) return json({ error: "INVALID_ACTION" }, 400);
      const pending = await env.X12O_DB.prepare("SELECT status FROM friendships WHERE requester_id = ? AND addressee_id = ?")
        .bind(requesterId, player.id).first();
      if (pending?.status !== "pending") return json({ error: "REQUEST_NOT_FOUND" }, 404);
      if (action === "accept") {
        await env.X12O_DB.prepare("UPDATE friendships SET status = 'accepted', updated_at = ? WHERE requester_id = ? AND addressee_id = ?")
          .bind(Date.now(), requesterId, player.id).run();
      } else {
        await env.X12O_DB.prepare("DELETE FROM friendships WHERE requester_id = ? AND addressee_id = ?")
          .bind(requesterId, player.id).run();
      }
      return json({ status: action === "accept" ? "accepted" : "declined" });
    }

    const friendRemove = path.match(/^\/v1\/friends\/([a-f0-9-]+)$/i);
    if (friendRemove && request.method === "DELETE") {
      const player = await authenticatedPlayer(request, env);
      if (!player) return json({ error: "UNAUTHORIZED" }, 401);
      const otherId = friendRemove[1];
      await env.X12O_DB.prepare("DELETE FROM friendships WHERE status = 'accepted' AND ((requester_id = ? AND addressee_id = ?) OR (requester_id = ? AND addressee_id = ?))")
        .bind(player.id, otherId, otherId, player.id).run();
      return json({ removed: true });
    }

    if (path === "/v1/challenges" && request.method === "GET") {
      if (!env.X12O_DB) return json({ error: "DATABASE_UNAVAILABLE" }, 503);
      const player = await authenticatedPlayer(request, env);
      if (!player) return json({ error: "UNAUTHORIZED" }, 401);
      const now = Date.now();
      await env.X12O_DB.prepare("UPDATE friend_challenges SET status = 'expired', updated_at = ? WHERE status = 'pending' AND expires_at <= ?")
        .bind(now, now).run();
      const result = await env.X12O_DB.prepare(
        "SELECT c.id, c.mode, c.status, c.created_at, c.expires_at, CASE WHEN c.requester_id = ? THEN 'outgoing' ELSE 'incoming' END AS direction, CASE WHEN c.requester_id = ? THEN c.addressee_id ELSE c.requester_id END AS player_id, CASE WHEN c.requester_id = ? THEN target.display_name ELSE sender.display_name END AS player_name FROM friend_challenges c JOIN players sender ON sender.id = c.requester_id JOIN players target ON target.id = c.addressee_id WHERE (c.requester_id = ? OR c.addressee_id = ?) AND c.status IN ('pending','accepted') AND c.expires_at > ? ORDER BY c.created_at DESC LIMIT 50"
      ).bind(player.id, player.id, player.id, player.id, player.id, now).all();
      return json({ challenges: result.results ?? [] });
    }

    if (path === "/v1/challenges" && request.method === "POST") {
      if (!env.X12O_DB) return json({ error: "DATABASE_UNAVAILABLE" }, 503);
      const player = await authenticatedPlayer(request, env);
      if (!player) return json({ error: "UNAUTHORIZED" }, 401);
      let body;
      try { body = await request.json(); } catch { return json({ error: "INVALID_JSON" }, 400); }
      const targetId = String(body?.playerId ?? "");
      if (!targetId || targetId === player.id) return json({ error: "INVALID_TARGET" }, 400);
      const target = await env.X12O_DB.prepare("SELECT id, display_name FROM players WHERE id = ?").bind(targetId).first();
      if (!target) return json({ error: "PLAYER_NOT_FOUND" }, 404);
      const friendship = await env.X12O_DB.prepare(
        "SELECT status FROM friendships WHERE status = 'accepted' AND ((requester_id = ? AND addressee_id = ?) OR (requester_id = ? AND addressee_id = ?)) LIMIT 1"
      ).bind(player.id, targetId, targetId, player.id).first();
      if (!friendship) return json({ error: "FRIENDS_ONLY" }, 403);
      const existing = await env.X12O_DB.prepare(
        "SELECT id FROM friend_challenges WHERE requester_id = ? AND addressee_id = ? AND status = 'pending' AND expires_at > ? LIMIT 1"
      ).bind(player.id, targetId, Date.now()).first();
      if (existing) return json({ error: "CHALLENGE_ALREADY_PENDING", challengeId: existing.id }, 409);
      const mode = body?.mode === "dominion" ? "dominion" : "classic";
      const challengeId = crypto.randomUUID();
      const now = Date.now();
      const expiresAt = now + ROOM_LIFETIME_MS;
      for (let attempt = 0; attempt < 8; attempt++) {
        const roomCode = randomString(8, CODE_ALPHABET);
        const hostToken = randomToken();
        const room = env.MATCH_ROOMS.getByName(roomCode);
        try {
          await room.createRoom({
            code: roomCode, hostToken, hostName: player.display_name, hostPlayerId: player.id,
            mode, ranked: false, now,
          });
          await env.X12O_DB.prepare(
            "INSERT INTO friend_challenges (id, requester_id, addressee_id, mode, room_code, host_token, status, created_at, updated_at, expires_at) VALUES (?, ?, ?, ?, ?, ?, 'pending', ?, ?, ?)"
          ).bind(challengeId, player.id, targetId, mode, roomCode, hostToken, now, now, expiresAt).run();
          return json({ id: challengeId, status: "pending", mode, playerName: target.display_name, expiresAt }, 201);
        } catch (error) {
          if (error instanceof Error && error.message === "ROOM_CODE_TAKEN") continue;
          return json({ error: "CHALLENGE_CREATION_FAILED" }, 503);
        }
      }
      return json({ error: "CHALLENGE_CREATION_FAILED" }, 503);
    }

    const challengeMatch = path.match(/^\/v1\/challenges\/([a-f0-9-]+)$/i);
    if (challengeMatch && request.method === "GET") {
      const player = await authenticatedPlayer(request, env);
      if (!player) return json({ error: "UNAUTHORIZED" }, 401);
      const challenge = await env.X12O_DB.prepare(
        "SELECT * FROM friend_challenges WHERE id = ? AND (requester_id = ? OR addressee_id = ?) LIMIT 1"
      ).bind(challengeMatch[1], player.id, player.id).first();
      if (!challenge) return json({ error: "CHALLENGE_NOT_FOUND" }, 404);
      if (challenge.expires_at <= Date.now() && challenge.status === "pending") {
        await env.X12O_DB.prepare("UPDATE friend_challenges SET status = 'expired', updated_at = ? WHERE id = ? AND status = 'pending'")
          .bind(Date.now(), challenge.id).run();
        return json({ id: challenge.id, status: "expired" });
      }
      if (challenge.status !== "accepted") return json({ id: challenge.id, status: challenge.status, mode: challenge.mode });
      const isHost = challenge.requester_id === player.id;
      const token = isHost ? challenge.host_token : challenge.guest_token;
      if (!token) return json({ error: "CHALLENGE_SESSION_UNAVAILABLE" }, 503);
      const state = await env.MATCH_ROOMS.getByName(challenge.room_code).getRoomState();
      if (!state) return json({ error: "ROOM_NOT_FOUND" }, 404);
      return json({
        id: challenge.id, status: "accepted",
        session: {
          roomCode: challenge.room_code, seat: isHost ? "x" : "o", token,
          inviteUrl: new URL("/invite/" + challenge.room_code, url.origin).toString(), state,
        },
      });
    }

    if (challengeMatch && request.method === "PATCH") {
      const player = await authenticatedPlayer(request, env);
      if (!player) return json({ error: "UNAUTHORIZED" }, 401);
      let body;
      try { body = await request.json(); } catch { return json({ error: "INVALID_JSON" }, 400); }
      const action = body?.action;
      if (!["accept", "decline", "cancel"].includes(action)) return json({ error: "INVALID_ACTION" }, 400);
      const challenge = await env.X12O_DB.prepare(
        "SELECT * FROM friend_challenges WHERE id = ? AND (requester_id = ? OR addressee_id = ?) LIMIT 1"
      ).bind(challengeMatch[1], player.id, player.id).first();
      if (!challenge) return json({ error: "CHALLENGE_NOT_FOUND" }, 404);
      const isHost = challenge.requester_id === player.id;
      if ((action === "cancel" && !isHost) || (action !== "cancel" && isHost)) return json({ error: "NOT_ALLOWED" }, 403);
      if (challenge.status !== "pending") return json({ error: "CHALLENGE_NOT_PENDING" }, 409);
      const now = Date.now();
      if (challenge.expires_at <= now) {
        await env.X12O_DB.prepare("UPDATE friend_challenges SET status = 'expired', updated_at = ? WHERE id = ?")
          .bind(now, challenge.id).run();
        return json({ error: "CHALLENGE_EXPIRED" }, 410);
      }
      if (action === "decline" || action === "cancel") {
        await env.X12O_DB.prepare("UPDATE friend_challenges SET status = ?, updated_at = ? WHERE id = ? AND status = 'pending'")
          .bind(action === "decline" ? "declined" : "cancelled", now, challenge.id).run();
        return json({ id: challenge.id, status: action === "decline" ? "declined" : "cancelled" });
      }
      const guestToken = randomToken();
      try {
        const state = await env.MATCH_ROOMS.getByName(challenge.room_code).joinRoom({
          guestToken, guestName: player.display_name, guestPlayerId: player.id,
        });
        await env.X12O_DB.prepare("UPDATE friend_challenges SET status = 'accepted', guest_token = ?, updated_at = ? WHERE id = ? AND status = 'pending'")
          .bind(guestToken, now, challenge.id).run();
        return json({
          id: challenge.id, status: "accepted",
          session: {
            roomCode: challenge.room_code, seat: "o", token: guestToken,
            inviteUrl: new URL("/invite/" + challenge.room_code, url.origin).toString(), state,
          },
        });
      } catch (error) {
        const message = error instanceof Error ? error.message : "ROOM_JOIN_FAILED";
        const status = message === "ROOM_FULL" ? 409 : message === "ROOM_NOT_FOUND" ? 404 : 400;
        return json({ error: message }, status);
      }
    }

    if (path === "/v1/leaderboard" && request.method === "GET") {
      if (!env.X12O_DB) return json({ error: "DATABASE_UNAVAILABLE" }, 503);
      const requestedLimit = Number(url.searchParams.get("limit") ?? 25);
      const limit = Number.isFinite(requestedLimit) ? Math.max(1, Math.min(50, Math.floor(requestedLimit))) : 25;
      const result = await env.X12O_DB.prepare(
        "SELECT id, display_name AS name, title, country, region, rating, level, wins, losses, draws, matches_played FROM players ORDER BY rating DESC, wins DESC, matches_played ASC, created_at ASC LIMIT ?"
      ).bind(limit).all();
      return json({ players: result.results ?? [] });
    }

    if (path === "/v1/players/me/matches" && request.method === "GET") {
      if (!env.X12O_DB) return json({ error: "DATABASE_UNAVAILABLE" }, 503);
      const player = await authenticatedPlayer(request, env);
      if (!player) return json({ error: "UNAUTHORIZED" }, 401);
      const requestedLimit = Number(url.searchParams.get("limit") ?? 20);
      const limit = Number.isFinite(requestedLimit) ? Math.max(1, Math.min(50, Math.floor(requestedLimit))) : 20;
      const result = await env.X12O_DB.prepare(
        "SELECT * FROM (" +
        "SELECT m.id, m.mode, m.status, m.score_x, m.score_o, m.winner, m.move_count, m.started_at, m.finished_at, s.seat, s.result, s.rating_before, s.rating_after, s.xp_earned, CASE WHEN s.seat = 'x' THEN o.display_name ELSE x.display_name END AS opponent_name, 0 AS replay_event_count FROM player_match_stats s JOIN matches m ON m.id = s.match_id LEFT JOIN players x ON x.id = m.player_x LEFT JOIN players o ON o.id = m.player_o WHERE s.player_id = ? " +
        "UNION ALL " +
        "SELECT m.id, 'nexus' AS mode, m.status, m.score_a AS score_x, m.score_b AS score_o, CASE m.winner WHEN 'A' THEN 'x' WHEN 'B' THEN 'o' ELSE 'draw' END AS winner, m.action_count AS move_count, m.started_at, m.finished_at, CASE s.seat WHEN 'A' THEN 'x' ELSE 'o' END AS seat, s.result, NULL AS rating_before, NULL AS rating_after, 0 AS xp_earned, CASE WHEN s.seat = 'A' THEN pb.display_name ELSE pa.display_name END AS opponent_name, (SELECT COUNT(*) FROM nexus_match_events e WHERE e.match_id = m.id) AS replay_event_count FROM nexus_player_match_stats s JOIN nexus_matches m ON m.id = s.match_id JOIN players pa ON pa.id = m.player_a JOIN players pb ON pb.id = m.player_b WHERE s.player_id = ?" +
        ") ORDER BY started_at DESC LIMIT ?"
      ).bind(player.id, player.id, limit).all();
      return json({ matches: result.results ?? [] });
    }

    if (path === "/v1/health" && request.method === "GET") {
      return json({ service: "X12O Match", status: "ok", protocol: 1 });
    }


    if (path === "/v2/nexus/matchmaking/join" && request.method === "POST") {
      let body;
      try { body = await request.json(); } catch { return json({ error: "INVALID_JSON" }, 400); }
      const player = await authenticatedPlayer(request, env);
      if (!player) return json({ error: "UNAUTHORIZED" }, 401);
      const format = body?.format ?? "standard_nexus";
      if (!NEXUS_FORMATS[format]) return json({ error: "INVALID_MATCH_FORMAT" }, 400);
      if (!Array.isArray(body?.forces) || body.forces.length !== 2 ||
          new Set(body.forces).size !== 2 || body.forces.some((force) => !NEXUS_FORCES.includes(force))) {
        return json({ error: "INVALID_FORCE_SELECTION" }, 400);
      }
      try {
        const result = await env.MATCHMAKING.getByName("global").enqueueNexus({
          name: player.display_name, playerId: player.id, forces: body.forces, format,
        });
        return json(result, 200);
      } catch (error) {
        return json({ error: error instanceof Error ? error.message : "MATCHMAKING_UNAVAILABLE" }, 503);
      }
    }

    const nexusQueue = path.match(/^\/v2\/nexus\/matchmaking\/([A-Za-z0-9_-]{30,64})$/);
    if (nexusQueue && request.method === "GET") {
      const player = await authenticatedPlayer(request, env);
      if (!player) return json({ error: "UNAUTHORIZED" }, 401);
      const result = await env.MATCHMAKING.getByName("global").poll(nexusQueue[1], player.id);
      return result.status === "not_found" ? json({ error: "QUEUE_TICKET_NOT_FOUND" }, 404) : json(result);
    }
    if (nexusQueue && request.method === "DELETE") {
      const player = await authenticatedPlayer(request, env);
      if (!player) return json({ error: "UNAUTHORIZED" }, 401);
      const result = await env.MATCHMAKING.getByName("global").cancel(nexusQueue[1], player.id);
      return json(result);
    }

    if (path === "/v1/matchmaking/join" && request.method === "POST") {
      let body;
      try { body = await request.json(); } catch { return json({ error: "INVALID_JSON" }, 400); }
      const player = await authenticatedPlayer(request, env);
      if (!player) return json({ error: "UNAUTHORIZED" }, 401);
      try {
        const result = await env.MATCHMAKING.getByName("global").enqueue({ name: player.display_name, mode: body?.mode, playerId: player.id });
        return json(result, 200);
      } catch {
        return json({ error: "MATCHMAKING_UNAVAILABLE" }, 503);
      }
    }

    const queueMatch = path.match(/^\/v1\/matchmaking\/([A-Za-z0-9_-]{30,64})$/);
    if (queueMatch && request.method === "GET") {
      const player = await authenticatedPlayer(request, env);
      if (!player) return json({ error: "UNAUTHORIZED" }, 401);
      const result = await env.MATCHMAKING.getByName("global").poll(queueMatch[1], player.id);
      return result.status === "not_found" ? json({ error: "QUEUE_TICKET_NOT_FOUND" }, 404) : json(result);
    }
    if (queueMatch && request.method === "DELETE") {
      const player = await authenticatedPlayer(request, env);
      if (!player) return json({ error: "UNAUTHORIZED" }, 401);
      const result = await env.MATCHMAKING.getByName("global").cancel(queueMatch[1], player.id);
      return json(result);
    }

    if (path === "/v1/rooms" && request.method === "POST") {
      let body;
      try { body = await request.json(); } catch { return json({ error: "INVALID_JSON" }, 400); }
      const player = await authenticatedPlayer(request, env);
      if (!player) return json({ error: "UNAUTHORIZED" }, 401);
      const hostName = player.display_name;
      for (let attempt = 0; attempt < 8; attempt++) {
        const code = randomString(8, CODE_ALPHABET);
        const hostToken = randomToken();
        const stub = env.MATCH_ROOMS.getByName(code);
        try {
          const requestedMode = body?.mode === "dominion" ? "dominion" : "classic";
          const state = await stub.createRoom({ code, hostToken, hostName, hostPlayerId: player.id, mode: requestedMode, now: Date.now() });
          return json({
            roomCode: code,
            seat: "x",
            token: hostToken,
            state,
            inviteUrl: new URL("/invite/" + code, url.origin).toString(),
          }, 201);
        } catch (error) {
          if (!(error instanceof Error) || error.message !== "ROOM_CODE_TAKEN") throw error;
        }
      }
      return json({ error: "ROOM_CREATION_FAILED" }, 503);
    }

    const joinMatch = path.match(/^\/v1\/rooms\/([A-HJ-NP-Z2-9]{8})\/join$/);
    if (joinMatch && request.method === "POST") {
      let body;
      try { body = await request.json(); } catch { return json({ error: "INVALID_JSON" }, 400); }
      const player = await authenticatedPlayer(request, env);
      if (!player) return json({ error: "UNAUTHORIZED" }, 401);
      const code = joinMatch[1];
      const guestToken = randomToken();
      try {
        const stub = env.MATCH_ROOMS.getByName(code);
        const state = await stub.joinRoom({ guestToken, guestName: player.display_name, guestPlayerId: player.id });
        return json({ roomCode: code, seat: "o", token: guestToken, state }, 200);
      } catch (error) {
        const message = error instanceof Error ? error.message : "ROOM_JOIN_FAILED";
        const status = message === "ROOM_FULL" ? 409 : message === "ROOM_NOT_FOUND" ? 404 : 400;
        return json({ error: message }, status);
      }
    }

    const roomMatch = path.match(/^\/v1\/rooms\/([A-HJ-NP-Z2-9]{8})$/);
    if (roomMatch && request.method === "GET") {
      const state = await env.MATCH_ROOMS.getByName(roomMatch[1]).getRoomState();
      return state ? json({ state }) : json({ error: "ROOM_NOT_FOUND" }, 404);
    }

    const connectMatch = path.match(/^\/v1\/rooms\/([A-HJ-NP-Z2-9]{8})\/connect$/);
    if (connectMatch && request.method === "GET") {
      if (request.headers.get("Upgrade")?.toLowerCase() !== "websocket") {
        return json({ error: "WEBSOCKET_REQUIRED" }, 426);
      }
      return env.MATCH_ROOMS.getByName(connectMatch[1]).fetch(request);
    }

    const inviteMatch = path.match(/^\/invite\/([A-HJ-NP-Z2-9]{8})$/);
    if (inviteMatch && request.method === "GET") {
      const state = await env.MATCH_ROOMS.getByName(inviteMatch[1]).getRoomState();
      if (!state) return new Response("This X12O room has expired.", { status: 404 });
      const html = `<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Join X12O room</title><style>body{margin:0;min-height:100vh;display:grid;place-items:center;background:#080d19;color:#fff;font:16px system-ui}.card{max-width:420px;margin:24px;padding:32px;border:1px solid #26334a;border-radius:24px;background:#111a2b;text-align:center}h1{letter-spacing:4px}strong{display:block;color:#55e6e0;font-size:38px;letter-spacing:8px;margin:22px 0}p{color:#8e9ab0;line-height:1.6}</style><main class="card"><h1>X12O</h1><p>${state.players.x ?? "A player"} invited you to a private 12×12 ${state.mode === "dominion" ? "DOMINION" : "CLASSIC"} match.</p><strong>${state.roomCode}</strong><p>Open X12O, choose <b>Online Rooms</b>, and enter this code to join.</p></main></html>`;
      return new Response(html, { headers: { "Content-Type": "text/html; charset=utf-8" } });
    }

    return json({ error: "NOT_FOUND" }, 404);
  },
};
