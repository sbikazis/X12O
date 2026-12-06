export const NEXUS_PROTOCOL_VERSION = 1;
export const NEXUS_RADIUS = 3;
export const NEXUS_ENERGY_CAP = 6;
export const NEXUS_ACTIONS_PER_TURN = 2;
export const NEXUS_FORCES = ["VOID", "TIDE", "NOVA", "LIFE", "CHAOS", "CHRONOS"];
export const DIRECTIONS = [[1, 0], [1, -1], [0, -1], [-1, 0], [-1, 1], [0, 1]];
export const RELAYS = [[0, 0], [2, 0], [0, 2], [-2, 2], [-2, 0], [0, -2], [2, -2]];
export const ANCHORS = { A: [3, 0], B: [-3, 0] };
export const STARTING_NODES = {
  A: [[3, -1], [2, -1]],
  B: [[-3, 1], [-2, 1]],
};

export const keyOf = ([q, r]) => `${q},${r}`;
export const parseKey = (key) => key.split(",").map(Number);
export const distance = (a, b) => {
  const dq = a[0] - b[0], dr = a[1] - b[1];
  return (Math.abs(dq) + Math.abs(dr) + Math.abs(dq + dr)) / 2;
};
export const insideBoard = ([q, r]) =>
  Number.isInteger(q) && Number.isInteger(r) &&
  Math.abs(q) <= 3 && Math.abs(r) <= 3 && Math.abs(q + r) <= 3;
export const neighbors = ([q, r]) => DIRECTIONS.map(([dq, dr]) => [q + dq, r + dr]).filter(insideBoard);
const opponent = (seat) => seat === "A" ? "B" : "A";
const fail = (code) => { throw new Error(code); };

export function applyNexusForfeit(state, loser, reason) {
  if (loser !== "A" && loser !== "B") fail("INVALID_FORFEIT_SEAT");
  state.status = "finished";
  state.winner = opponent(loser);
  state.finishReason = reason;
  return state;
}
const sameCell = (a, b) => a[0] === b[0] && a[1] === b[1];

export function createNexusState({ players, forces, endless = false, now = Date.now() }) {
  if (!players?.A?.id || !players?.B?.id) fail("TWO_PLAYERS_REQUIRED");
  for (const seat of ["A", "B"]) {
    const selected = forces?.[seat];
    if (!Array.isArray(selected) || selected.length !== 2 ||
        new Set(selected).size !== 2 || selected.some((f) => !NEXUS_FORCES.includes(f))) {
      fail("INVALID_FORCE_SELECTION");
    }
  }
  const nodes = [];
  for (const seat of ["A", "B"]) {
    STARTING_NODES[seat].forEach((position, index) => nodes.push({
      id: `${seat.toLowerCase()}-${index + 1}`, owner: seat, position,
      shielded: false, overcharged: false,
    }));
  }
  return {
    protocol: NEXUS_PROTOCOL_VERSION,
    status: "playing",
    players: { A: { id: players.A.id, name: players.A.name }, B: { id: players.B.id, name: players.B.name } },
    nodes, energy: { A: 3, B: 3 }, ap: { A: 1, B: 0 },
    completedTurns: { A: 0, B: 0 }, active: "A", turnNumber: 1,
    nextNodeSequence: 3, forces: { A: [...forces.A], B: [...forces.B] },
    usedForces: { A: [], B: [] }, lastForceTurn: { A: {}, B: {} },
    tideLinks: [], suppressedRelays: [], crownWardsUsed: [],
    crownProtectedRelays: { A: [], B: [] },
    lastMove: null, lastMoves: { A: null, B: null }, lastDestruction: null,
    endless: endless === true, revision: 0, createdAt: now, updatedAt: now,
    dominanceClaim: null, winner: null, finishReason: null,
    roundTactical: { A: 0, B: 0 }, roundFormations: { A: [], B: [] },
    bridgeMoveDiscount: { A: false, B: false },
  };
}

export function connectedNodeIds(state, seat) {
  const owned = state.nodes.filter((node) => node.owner === seat);
  const byPosition = new Map(owned.map((node) => [keyOf(node.position), node]));
  const connected = new Set(), queue = [];
  for (const cell of neighbors(ANCHORS[seat])) {
    const node = byPosition.get(keyOf(cell));
    if (node && !connected.has(node.id)) { connected.add(node.id); queue.push(node); }
  }
  for (const link of state.tideLinks) {
    if (link.owner !== seat || !link.connectsToAnchor) continue;
    const node = owned.find((item) => item.id === link.nodeId);
    if (node && !connected.has(node.id)) { connected.add(node.id); queue.push(node); }
  }
  for (let i = 0; i < queue.length; i++) {
    const current = queue[i];
    for (const cell of neighbors(current.position)) {
      const node = byPosition.get(keyOf(cell));
      if (node && !connected.has(node.id)) { connected.add(node.id); queue.push(node); }
    }
    for (const link of state.tideLinks.filter((item) => item.owner === seat)) {
      const linkedId = link.nodeId === current.id
        ? link.connectedNodeId
        : link.connectedNodeId === current.id ? link.nodeId : null;
      const node = linkedId ? owned.find((item) => item.id === linkedId) : null;
      if (node && !connected.has(node.id)) { connected.add(node.id); queue.push(node); }
    }
  }
  return connected;
}

const nodeAt = (state, position) => state.nodes.find((node) => sameCell(node.position, position));
const empty = (state, position) => insideBoard(position) &&
  !Object.values(ANCHORS).some((anchor) => sameCell(anchor, position)) && !nodeAt(state, position);
const adjacent = (a, b) => distance(a, b) === 1;
const clone = (state) => structuredClone(state);

function advanceTurn(state) {
  const current = state.active, next = opponent(current);
  state.completedTurns[current]++;
  state.active = next;
  state.turnNumber++;
  state.ap[next] = state.completedTurns[next] === 0
    ? (state.completedTurns[current] === 1 ? NEXUS_ACTIONS_PER_TURN : 1)
    : NEXUS_ACTIONS_PER_TURN;
  if (state.completedTurns[next] > 0) state.energy[next] = Math.min(NEXUS_ENERGY_CAP, state.energy[next] + 2);
  state.tideLinks = state.tideLinks.filter((link) => !(link.owner === next && link.createdAtTurn < state.turnNumber));
  return state;
}

function spend(state, seat, apCost, energyCost) {
  if (state.active !== seat) fail("NOT_YOUR_TURN");
  if (state.status !== "playing") fail("MATCH_NOT_ACTIVE");
  if (state.ap[seat] < apCost) fail("NO_ACTION_POINTS");
  if (state.energy[seat] < energyCost) fail("NOT_ENOUGH_ENERGY");
  state.ap[seat] -= apCost;
  state.energy[seat] -= energyCost;
}

function controlledRelays(state, seat) {
  const connected = connectedNodeIds(state, seat);
  return RELAYS.filter((relay) => {
    if (state.suppressedRelays.some((cell) => sameCell(cell, relay))) return false;
    const node = nodeAt(state, relay);
    return node?.owner === seat && connected.has(node.id);
  });
}

function hasNexusDominance(state, seat) {
  const controlled = controlledRelays(state, seat);
  const center = controlled.some((relay) => sameCell(relay, [0, 0]));
  const outer = controlled.filter((relay) => !sameCell(relay, [0, 0])).length;
  return center && outer >= 4;
}

function canReconnectAtTurnStart(state, seat) {
  const connected = connectedNodeIds(state, seat);
  if (connected.size > 0) return true;
  const anchorCells = neighbors(ANCHORS[seat]);
  if (state.energy[seat] >= 1 && state.ap[seat] > 0 && anchorCells.some((cell) => empty(state, cell))) return true;
  if (abilityAvailable(state, seat, "TIDE") &&
      state.nodes.some((node) => node.owner === seat && !connected.has(node.id))) return true;
  const record = state.lastDestruction;
  if (abilityAvailable(state, seat, "LIFE") && record &&
      record.owner === seat && record.destroyedBy === opponent(seat) &&
      record.turnNumber === state.turnNumber - 1) {
    const candidates = empty(state, record.position)
      ? [record.position]
      : neighbors(record.position).filter((cell) => empty(state, cell));
    if (candidates.some((cell) => anchorCells.some((anchorCell) => sameCell(anchorCell, cell)))) return true;
  }
  return false;
}

function adjudicate(state, turnAdvanced = false) {
  if (state.status !== "playing") return state;
  let claim = state.dominanceClaim;
  if (claim) {
    const stillDominant = hasNexusDominance(state, claim.player);
    if (!stillDominant) {
      state.dominanceClaim = null;
      claim = null;
    } else if (state.completedTurns[opponent(claim.player)] > claim.opponentCompletedTurns) {
      state.status = "finished";
      state.winner = claim.player;
      state.finishReason = "nexus_dominance";
      return state;
    }
  }
  if (!claim) {
    for (const seat of ["A", "B"]) {
      if (hasNexusDominance(state, seat)) {
        state.dominanceClaim = {
          player: seat,
          opponentCompletedTurns: state.completedTurns[opponent(seat)],
        };
        break;
      }
    }
  }
  if (turnAdvanced && !canReconnectAtTurnStart(state, state.active)) {
    state.status = "finished";
    state.winner = opponent(state.active);
    state.finishReason = "core_collapse";
  }
  return state;
}

function formationTypes(state, seat) {
  const connected = connectedNodeIds(state, seat);
  const nodes = state.nodes.filter((node) => node.owner === seat && connected.has(node.id));
  let triad = false;
  for (let i = 0; i < nodes.length && !triad; i++) {
    for (let j = i + 1; j < nodes.length && !triad; j++) {
      for (let k = j + 1; k < nodes.length; k++) {
        if (adjacent(nodes[i].position, nodes[j].position) &&
            adjacent(nodes[i].position, nodes[k].position) &&
            adjacent(nodes[j].position, nodes[k].position)) { triad = true; break; }
      }
    }
  }
  // Formation geometry depends on connected nodes occupying Relay cells;
  // CHAOS suppresses scoring control, not the physical formation itself.
  const relayNodes = nodes.filter((node) =>
    RELAYS.some((relay) => sameCell(relay, node.position)),
  );
  let bridge = false;
  for (const start of relayNodes) {
    const queue = [{ node: start, length: 1 }];
    const visited = new Set([start.id]);
    for (let index = 0; index < queue.length && !bridge; index++) {
      const current = queue[index];
      if (current.length >= 4 && relayNodes.some((relayNode) =>
        relayNode.id !== start.id && relayNode.id === current.node.id)) {
        bridge = true;
        break;
      }
      for (const next of nodes) {
        if (!visited.has(next.id) && adjacent(current.node.position, next.position)) {
          visited.add(next.id);
          queue.push({ node: next, length: current.length + 1 });
        }
      }
    }
    if (bridge) break;
  }
  const result = [];
  if (triad) result.push("TRIAD");
  if (bridge) result.push("BRIDGE");
  if (RELAYS.some((relay) => hasCrown(state, seat, relay))) result.push("CROWN");
  return result;
}

function recordRoundMetrics(
  state, seat, enemyConnectedBefore, destroyedEnemyCount = 0,
  includeOpponentFormations = false,
) {
  state.crownProtectedRelays ??= { A: [], B: [] };
  const formationSeats = includeOpponentFormations ? ["A", "B"] : [seat];
  for (const owner of formationSeats) {
    for (const relay of RELAYS) {
      if (hasCrown(state, owner, relay) &&
          !state.crownProtectedRelays[owner].some((cell) => sameCell(cell, relay))) {
        state.crownProtectedRelays[owner].push([...relay]);
      }
    }
  }
  const enemyAfter = connectedNodeIds(state, opponent(seat)).size;
  state.roundTactical[seat] += Math.max(0, enemyConnectedBefore - enemyAfter - destroyedEnemyCount);
  for (const owner of formationSeats) {
    for (const formation of formationTypes(state, owner)) {
      if (state.roundFormations[owner].includes(formation)) continue;
      state.roundFormations[owner].push(formation);
      if (formation === "TRIAD") {
        state.energy[owner] = Math.min(NEXUS_ENERGY_CAP, state.energy[owner] + 1);
      } else if (formation === "BRIDGE") {
        state.bridgeMoveDiscount[owner] = true;
      }
    }
  }
}

export function applyNexusAction(current, seat, action) {
  const state = clone(current);
  if (!action || typeof action.type !== "string") fail("INVALID_ACTION");
  const target = action.target, source = action.source;
  const connected = connectedNodeIds(state, seat);
  const enemyConnectedBefore = connectedNodeIds(state, opponent(seat)).size;
  let destroyedEnemyCount = 0;
  if (action.type === "deploy") {
    if (!Array.isArray(target) || !insideBoard(target) || !empty(state, target)) fail("INVALID_DEPLOY_TARGET");
    const canReach = neighbors(target).some((cell) => sameCell(cell, ANCHORS[seat]) ||
      (nodeAt(state, cell)?.owner === seat && connected.has(nodeAt(state, cell).id)));
    if (!canReach) fail("DEPLOY_OUT_OF_NETWORK");
    spend(state, seat, 1, 1);
    state.nodes.push({ id: `${seat.toLowerCase()}-${state.nextNodeSequence++}`, owner: seat, position: target, shielded: false, overcharged: false });
  } else if (action.type === "move") {
    const node = Array.isArray(source) ? nodeAt(state, source) : null;
    if (!node || node.owner !== seat || !connected.has(node.id)) fail("MOVE_REQUIRES_CONNECTED_NODE");
    if (!Array.isArray(target) || !adjacent(source, target) || !empty(state, target)) fail("INVALID_MOVE_TARGET");
    spend(state, seat, 1, state.bridgeMoveDiscount[seat] ? 0 : 1);
    state.bridgeMoveDiscount[seat] = false;
    const moveRecord = { owner: seat, nodeId: node.id, from: source, to: target, turnNumber: state.turnNumber };
    state.lastMoves ??= { A: null, B: null };
    if (state.lastMove?.owner && !state.lastMoves[state.lastMove.owner]) {
      state.lastMoves[state.lastMove.owner] = state.lastMove;
    }
    state.lastMove = moveRecord;
    state.lastMoves[seat] = moveRecord;
    node.position = target;
  } else if (action.type === "strike") {
    const attacker = Array.isArray(source) ? nodeAt(state, source) : null;
    const victim = Array.isArray(target) ? nodeAt(state, target) : null;
    if (!attacker || attacker.owner !== seat || !connected.has(attacker.id)) fail("STRIKE_REQUIRES_CONNECTED_NODE");
    if (!victim || victim.owner === seat || !adjacent(source, target)) fail("INVALID_STRIKE_TARGET");
    spend(state, seat, 1, 2);
    state.roundTactical[seat] += victim.shielded ? 0.5 : 2;
    if (victim.shielded) {
      const retaliates = victim.overcharged;
      victim.shielded = false; victim.overcharged = false;
      if (retaliates) state.energy[seat] = Math.max(0, state.energy[seat] - 1);
    } else {
      destroyedEnemyCount = 1;
      state.nodes = state.nodes.filter((node) => node.id !== victim.id);
      state.lastDestruction = { owner: victim.owner, nodeId: victim.id, position: victim.position, destroyedBy: seat, turnNumber: state.turnNumber };
    }
  } else if (action.type === "fortify") {
    const node = Array.isArray(target) ? nodeAt(state, target) : null;
    if (!node || node.owner !== seat || node.shielded) fail("INVALID_FORTIFY_TARGET");
    spend(state, seat, 1, 1); node.shielded = true;
  } else if (action.type === "wait") {
    spend(state, seat, 1, 0);
  } else {
    fail("UNKNOWN_ACTION");
  }
  recordRoundMetrics(state, seat, enemyConnectedBefore, destroyedEnemyCount);
  state.revision++;
  state.updatedAt = Date.now();
  const turnAdvanced = state.ap[seat] === 0;
  if (turnAdvanced) advanceTurn(state);
  return adjudicate(state, turnAdvanced);
}

function abilityAvailable(state, seat, force) {
  if (!state.forces[seat].includes(force)) return false;
  if (state.energy[seat] < (force === "NOVA" ? 2 : 3)) return false;
  if (!state.endless) return !state.usedForces[seat].includes(force);
  const last = state.lastForceTurn[seat][force];
  return last === undefined || state.completedTurns[seat] - last >= 10;
}

function hasCrown(state, seat, relay) {
  const connected = connectedNodeIds(state, seat);
  const ring = neighbors(relay);
  for (const parity of [0, 1]) {
    const positions = ring.filter((_, index) => index % 2 === parity);
    if (positions.length !== 3) continue;
    if (positions.every((position) => {
      const node = nodeAt(state, position);
      return node?.owner === seat && connected.has(node.id);
    })) return true;
  }
  return false;
}

export function applyNexusAbility(current, seat, command) {
  const state = clone(current), force = command?.force, source = command?.source, target = command?.target;
  state.crownProtectedRelays ??= { A: [], B: [] };
  if (!NEXUS_FORCES.includes(force) || !abilityAvailable(state, seat, force)) fail("FORCE_UNAVAILABLE");
  if (state.active !== seat || state.status !== "playing" || state.ap[seat] < 1) fail("NOT_YOUR_TURN");
  const cost = force === "NOVA" ? 2 : 3;
  const connected = connectedNodeIds(state, seat), enemyConnected = connectedNodeIds(state, opponent(seat));
  const enemyConnectedBefore = enemyConnected.size;
  const own = (position) => nodeAt(state, position)?.owner === seat ? nodeAt(state, position) : null;
  const enemy = (position) => nodeAt(state, position)?.owner === opponent(seat) ? nodeAt(state, position) : null;
  const markUsed = () => {
    state.energy[seat] -= cost; state.ap[seat]--;
    state.usedForces[seat].push(force); state.lastForceTurn[seat][force] = state.completedTurns[seat];
  };
  if (force === "VOID") {
    const victim = enemy(source);
    if (!victim || !state.nodes.some((node) => node.owner === seat && connected.has(node.id) && adjacent(node.position, source))) fail("INVALID_VOID_SOURCE");
    if (!Array.isArray(target) || !adjacent(source, target) || !empty(state, target)) fail("INVALID_VOID_TARGET");
    markUsed();
    if (victim.shielded) {
      const retaliates = victim.overcharged;
      victim.shielded = false; victim.overcharged = false;
      if (retaliates) state.energy[seat] = Math.max(0, state.energy[seat] - 1);
    } else victim.position = target;
  } else if (force === "TIDE") {
    const node = own(source);
    if (!node || connected.has(node.id)) fail("INVALID_TIDE_SOURCE");
    const endpoint = Array.isArray(target) && sameCell(target, ANCHORS[seat]) ? null : own(target);
    if (!endpoint && !(Array.isArray(target) && sameCell(target, ANCHORS[seat]))) fail("INVALID_TIDE_TARGET");
    if (endpoint && !connected.has(endpoint.id)) fail("TIDE_ENDPOINT_NOT_CONNECTED");
    markUsed();
    state.tideLinks = state.tideLinks.filter((link) => link.nodeId !== node.id);
    state.tideLinks.push({ owner: seat, nodeId: node.id, connectedNodeId: endpoint?.id ?? null, connectsToAnchor: !endpoint, createdAtTurn: state.turnNumber });
  } else if (force === "NOVA") {
    const node = own(target);
    if (!node || !connected.has(node.id) || node.shielded) fail("INVALID_NOVA_TARGET");
    markUsed(); node.shielded = true; node.overcharged = true;
  } else if (force === "LIFE") {
    const record = state.lastDestruction;
    if (!record || record.owner !== seat || record.destroyedBy !== opponent(seat) || record.turnNumber !== state.turnNumber - 1 || !Array.isArray(target)) fail("LIFE_NOT_AVAILABLE");
    if (!empty(state, target) || !(sameCell(target, record.position) || adjacent(target, record.position))) fail("INVALID_LIFE_TARGET");
    markUsed();
    state.nodes.push({ id: record.nodeId, owner: seat, position: target, shielded: false, overcharged: false });
    state.lastDestruction = null;
  } else if (force === "CHAOS") {
    const relay = RELAYS.find((cell) => Array.isArray(target) && sameCell(cell, target));
    const victim = relay && enemy(target);
    if (!victim || !enemyConnected.has(victim.id) || state.suppressedRelays.some((cell) => sameCell(cell, target))) fail("INVALID_CHAOS_TARGET");
    markUsed();
    const wardKey = keyOf(target);
    const wardAlreadyUsed = state.crownWardsUsed.some((cell) => keyOf(cell) === wardKey);
    const protectedRelays = state.crownProtectedRelays[opponent(seat)] ?? [];
    if (protectedRelays.some((cell) => sameCell(cell, target)) && !wardAlreadyUsed) {
      state.crownWardsUsed.push(target);
    } else {
      state.suppressedRelays.push(target);
    }
  } else if (force === "CHRONOS") {
    const record = state.lastMoves?.[seat] ??
      (state.lastMove?.owner === seat ? state.lastMove : null);
    const node = Array.isArray(source) ? own(source) : null;
    if (!record || record.turnNumber !== state.turnNumber - 2 ||
        !node || node.id !== record.nodeId || !Array.isArray(target) ||
        !sameCell(target, record.from) || !empty(state, target)) fail("CHRONOS_NOT_AVAILABLE");
    markUsed();
    node.position = target;
    state.lastMoves ??= { A: null, B: null };
    state.lastMoves[seat] = null;
    if (state.lastMove?.owner === seat &&
        state.lastMove.nodeId === record.nodeId &&
        state.lastMove.turnNumber === record.turnNumber) {
      state.lastMove = null;
    }
  }
  recordRoundMetrics(state, seat, enemyConnectedBefore, 0, force === "VOID");
  state.revision++; state.updatedAt = Date.now();
  const turnAdvanced = state.ap[seat] === 0;
  if (turnAdvanced) advanceTurn(state);
  return adjudicate(state, turnAdvanced);
}

export function beginNexusRound(current, firstPlayer) {
  const state = clone(current);
  if (!["A", "B"].includes(firstPlayer)) fail("INVALID_FIRST_PLAYER");
  state.usedForces = { A: [], B: [] };
  state.suppressedRelays = [];
  state.crownWardsUsed = [];
  state.crownProtectedRelays = { A: [], B: [] };
  state.tideLinks = [];
  const openingAp = state.completedTurns[firstPlayer] === 0 ? 1 : NEXUS_ACTIONS_PER_TURN;
  state.ap = firstPlayer === "A"
    ? { A: openingAp, B: 0 }
    : { A: 0, B: openingAp };
  state.active = firstPlayer;
  // A round break is not a player turn: preserve turn-scoped LIFE/CHRONOS
  // windows and any pending NEXUS DOMINANCE response across the break.
  state.roundTactical = { A: 0, B: 0 };
  state.roundFormations = { A: [], B: [] };
  state.bridgeMoveDiscount = { A: false, B: false };
  state.revision++;
  state.updatedAt = Date.now();
  return state;
}

export function publicNexusState(state) {
  const { tokens, ...safe } = state;
  safe.players = {
    A: safe.players?.A ? { name: safe.players.A.name } : null,
    B: safe.players?.B ? { name: safe.players.B.name } : null,
  };
  return structuredClone(safe);
}
