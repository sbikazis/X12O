import { RELAYS, connectedNodeIds, keyOf } from "./nexus_rules.js";

export const NEXUS_FORMATS = Object.freeze({
  quick_rift: { rounds: 1, roundMs: 300_000, breakMs: 0, bankMs: 180_000, reconnectGraceMs: 45_000 },
  standard_nexus: { rounds: 3, roundMs: 180_000, breakMs: 30_000, bankMs: 110_000, reconnectGraceMs: 45_000 },
  champions_rift: { rounds: 3, roundMs: 300_000, breakMs: 45_000, bankMs: 180_000, reconnectGraceMs: 45_000 },
  endless_convergence: { rounds: 0, roundMs: 0, breakMs: 0, bankMs: 300_000, reconnectGraceMs: 45_000 },
});

export function reconnectGraceExpired(disconnectedAt, now, graceMs) {
  return Number.isFinite(disconnectedAt) && now >= disconnectedAt + graceMs;
}

export function disconnectedActiveLoser(disconnectedAt, activeSeat, now, graceMs) {
  return reconnectGraceExpired(disconnectedAt, now, graceMs) ? activeSeat : null;
}

const outerRelays = RELAYS.filter(([q, r]) => q !== 0 || r !== 0);
const nodeAt = (state, position) => state.nodes.find((node) => keyOf(node.position) === keyOf(position));

export function createNexusClock(format = "standard_nexus", now = Date.now()) {
  const rules = NEXUS_FORMATS[format] ?? NEXUS_FORMATS.standard_nexus;
  return {
    format: NEXUS_FORMATS[format] ? format : "standard_nexus",
    round: 1,
    rounds: rules.rounds,
    roundRemainingMs: rules.roundMs,
    breakRemainingMs: 0,
    banksMs: { A: rules.bankMs, B: rules.bankMs },
    actionDeadlineAt: now + 25_000,
    lastTickAt: now,
    status: "playing",
    violations: { A: 0, B: 0 },
    scorecards: [],
    totals: { A: 0, B: 0 },
    raw: null,
  };
}

export function beginRoundClock(clock, now = Date.now()) {
  clock.status = "playing";
  clock.roundRemainingMs = NEXUS_FORMATS[clock.format].roundMs;
  clock.breakRemainingMs = 0;
  clock.banksMs = { A: NEXUS_FORMATS[clock.format].bankMs, B: NEXUS_FORMATS[clock.format].bankMs };
  clock.actionDeadlineAt = now + 25_000;
  clock.lastTickAt = now;
  clock.raw = {
    outerRelayMs: { A: 0, B: 0 },
    centerRelayMs: { A: 0, B: 0 },
    connectedNodeMs: { A: 0, B: 0 },
    ownedNodeMs: { A: 0, B: 0 },
    tactical: { A: 0, B: 0 },
    formations: { A: 0, B: 0 },
  };
  clock.centerClaim = null;
}

export function suddenConvergenceFirstPlayer(lastRoundOpener) {
  if (lastRoundOpener !== "A" && lastRoundOpener !== "B") throw new Error("INVALID_FIRST_PLAYER");
  return lastRoundOpener === "A" ? "B" : "A";
}

export const SUDDEN_CONVERGENCE_MS = 60_000;

export function beginSuddenConvergence(clock, now = Date.now()) {
  clock.suddenConvergence = {
    durationMs: SUDDEN_CONVERGENCE_MS, remainingMs: SUDDEN_CONVERGENCE_MS,
    startedAt: now, lastTickAt: now,
    raw: { outerRelayMs: { A: 0, B: 0 }, centerRelayMs: { A: 0, B: 0 } },
    result: null,
  };
  clock.status = "playing";
  clock.lastTickAt = now;
  clock.actionDeadlineAt = now + 25_000;
  return clock.suddenConvergence;
}

export function judgeSuddenConvergence(clock) {
  const raw = clock.suddenConvergence?.raw ?? {
    outerRelayMs: { A: 0, B: 0 }, centerRelayMs: { A: 0, B: 0 },
  };
  let winner = "draw";
  if (Math.abs(raw.outerRelayMs.A - raw.outerRelayMs.B) > 0.000001) {
    winner = raw.outerRelayMs.A > raw.outerRelayMs.B ? "A" : "B";
  } else if (Math.abs(raw.centerRelayMs.A - raw.centerRelayMs.B) > 0.000001) {
    winner = raw.centerRelayMs.A > raw.centerRelayMs.B ? "A" : "B";
  }
  return { durationMs: SUDDEN_CONVERGENCE_MS, raw: structuredClone(raw), winner };
}

function accrueRelayControl(raw, state, credited) {
  if (!raw || credited <= 0 || state.status !== "playing") return;
  for (const owner of ["A", "B"]) {
    const connected = connectedNodeIds(state, owner);
    const relays = outerRelays.filter((relay) => {
      if (state.suppressedRelays.some((cell) => keyOf(cell) === keyOf(relay))) return false;
      const node = nodeAt(state, relay);
      return node?.owner === owner && connected.has(node.id);
    });
    raw.outerRelayMs[owner] += relays.length * credited;
    const center = nodeAt(state, [0, 0]);
    if (center?.owner === owner && connected.has(center.id) &&
        !state.suppressedRelays.some((cell) => keyOf(cell) === "0,0")) {
      raw.centerRelayMs[owner] += credited;
    }
  }
}

export function accrueNexusClock(clock, state, now = Date.now()) {
  if (clock.status !== "playing") return 0;
  if (clock.suddenConvergence && !clock.suddenConvergence.result) {
    const sudden = clock.suddenConvergence;
    const effectiveNow = Math.max(now, sudden.lastTickAt);
    const elapsed = effectiveNow - sudden.lastTickAt;
    const credited = Math.min(elapsed, sudden.remainingMs);
    accrueRelayControl(sudden.raw, state, credited);
    sudden.remainingMs = Math.max(0, sudden.remainingMs - credited);
    sudden.lastTickAt = effectiveNow;
    clock.lastTickAt = effectiveNow;
    return credited;
  }
  // Wall-clock corrections must never move an authoritative match clock
  // backwards and then cause the same interval to be charged twice.
  const effectiveNow = Math.max(now, clock.lastTickAt);
  const elapsed = effectiveNow - clock.lastTickAt;
  const credited = clock.rounds === 0 ? elapsed : Math.min(elapsed, clock.roundRemainingMs);
  const seat = state.active;
  clock.banksMs[seat] = Math.max(0, clock.banksMs[seat] - credited);
  if (clock.rounds !== 0) clock.roundRemainingMs = Math.max(0, clock.roundRemainingMs - credited);
  if (clock.raw && credited > 0 && state.status === "playing") {
    for (const owner of ["A", "B"]) {
      const connected = connectedNodeIds(state, owner);
      const ownedNodes = state.nodes.filter((node) => node.owner === owner);
      clock.raw.connectedNodeMs[owner] += connected.size * credited;
      clock.raw.ownedNodeMs[owner] += ownedNodes.length * credited;
      const relays = outerRelays.filter((relay) => {
        if (state.suppressedRelays.some((cell) => keyOf(cell) === keyOf(relay))) return false;
        const node = nodeAt(state, relay);
        return node?.owner === owner && connected.has(node.id);
      });
      clock.raw.outerRelayMs[owner] += relays.length * credited;
    }
    accrueCentralRelayControl(clock, state, credited);
  }
  clock.lastTickAt = effectiveNow;
  return credited;
}

function accrueCentralRelayControl(clock, state, credited) {
  if (!clock.raw || credited <= 0 || state.status !== "playing") return;
  const center = nodeAt(state, [0, 0]);
  const connected = center ? connectedNodeIds(state, center.owner) : new Set();
  const owner = center && connected.has(center.id) &&
      !state.suppressedRelays.some((cell) => keyOf(cell) === "0,0")
    ? center.owner
    : null;
  if (!owner) {
    clock.centerClaim = null;
    return;
  }
  const opponentTurns = state.completedTurns[owner === "A" ? "B" : "A"];
  if (clock.centerClaim?.owner !== owner) {
    clock.centerClaim = { owner, opponentTurnsAtClaim: opponentTurns };
    return;
  }
  if (opponentTurns > clock.centerClaim.opponentTurnsAtClaim) {
    clock.raw.centerRelayMs[owner] += credited;
  }
}

function splitPoints(rawA, rawB, weight) {
  // Match Dart NexusJudgeScorecard: invalid/negative performance never
  // creates negative points or reverses a category result.
  rawA = Number.isFinite(rawA) ? Math.max(0, rawA) : 0;
  rawB = Number.isFinite(rawB) ? Math.max(0, rawB) : 0;
  if (rawA + rawB === 0) return [weight / 2, weight / 2];
  return [weight * rawA / (rawA + rawB), weight * rawB / (rawA + rawB)];
}

export function judgeNexusRound(clock) {
  const raw = clock.raw ?? {
    outerRelayMs: { A: 0, B: 0 }, centerRelayMs: { A: 0, B: 0 },
    connectedNodeMs: { A: 0, B: 0 }, ownedNodeMs: { A: 0, B: 0 },
    tactical: { A: 0, B: 0 }, formations: { A: 0, B: 0 },
  };
  const integrity = (seat) => raw.ownedNodeMs[seat] > 0
    ? raw.connectedNodeMs[seat] / raw.ownedNodeMs[seat]
    : raw.connectedNodeMs[seat];
  const categories = [
    { key: "outerRelayControl", weight: 40, values: raw.outerRelayMs },
    { key: "networkIntegrity", weight: 20, values: { A: integrity("A"), B: integrity("B") } },
    { key: "centralRelayControl", weight: 15, values: raw.centerRelayMs },
    { key: "tacticalImpact", weight: 15, values: raw.tactical },
    { key: "constellationMastery", weight: 10, values: raw.formations },
  ];
  const scores = { A: 0, B: 0 };
  const breakdown = {};
  for (const category of categories) {
    const [a, b] = splitPoints(category.values.A, category.values.B, category.weight);
    scores.A += a; scores.B += b;
    breakdown[category.key] = { A: a, B: b, weight: category.weight };
  }
  const winner = Math.abs(scores.A - scores.B) < 0.000001 ? "draw" : scores.A > scores.B ? "A" : "B";
  return { round: clock.round, scores, breakdown, raw, winner };
}

export function compareNexusTotals(totals, scorecards) {
  const safe = (value) => Number.isFinite(value) ? Math.max(0, value) : 0;
  const compare = (a, b) => {
    const left = safe(a), right = safe(b);
    if (left - right > 0.000001) return 1;
    if (right - left > 0.000001) return -1;
    return 0;
  };
  const points = compare(totals.A, totals.B);
  if (points !== 0) return points > 0 ? "A" : "B";

  const sum = (key, seat) => scorecards.reduce((value, card) =>
    value + safe(card.raw?.[key]?.[seat] ?? 0), 0);
  const outer = compare(sum("outerRelayMs", "A"), sum("outerRelayMs", "B"));
  if (outer !== 0) return outer > 0 ? "A" : "B";

  const center = compare(sum("centerRelayMs", "A"), sum("centerRelayMs", "B"));
  if (center !== 0) return center > 0 ? "A" : "B";

  // Aggregate the raw numerator and denominator across the entire match.
  // Do not sum or average per-round ratios: that changes the weight of rounds.
  const integrity = (seat) => {
    const connected = sum("connectedNodeMs", seat);
    const owned = sum("ownedNodeMs", seat);
    return owned > 0 ? connected / owned : connected;
  };
  const network = compare(integrity("A"), integrity("B"));
  if (network !== 0) return network > 0 ? "A" : "B";

  const tactical = compare(sum("tactical", "A"), sum("tactical", "B"));
  if (tactical !== 0) return tactical > 0 ? "A" : "B";
  return "draw";
}
