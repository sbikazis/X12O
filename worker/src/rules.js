export const BOARD_SIZE = 12;
export const BOARD_CELLS = BOARD_SIZE * BOARD_SIZE;
const DIRECTIONS = [[0, 1], [1, 0], [1, 1], [1, -1]];
const ABILITY_COST = { erase: 3, shield: 2, block: 2, swap: 4, doubleMove: 5, scanner: 1 };

export function pointsForMove(board, index, mark) {
  if (!Array.isArray(board) || board.length !== BOARD_CELLS || !Number.isInteger(index) || index < 0 || index >= BOARD_CELLS || (mark !== "x" && mark !== "o")) throw new RangeError("Invalid board, cell, or mark.");
  const row = Math.floor(index / BOARD_SIZE), col = index % BOARD_SIZE;
  let points = 0;
  for (const [dr, dc] of DIRECTIONS) for (let offset = -2; offset <= 0; offset++) {
    const sr = row + dr * offset, sc = col + dc * offset, er = sr + dr * 2, ec = sc + dc * 2;
    if (sr < 0 || sr >= BOARD_SIZE || sc < 0 || sc >= BOARD_SIZE || er < 0 || er >= BOARD_SIZE || ec < 0 || ec >= BOARD_SIZE) continue;
    let matches = true;
    for (let step = 0; step < 3; step++) if (board[(sr + dr * step) * BOARD_SIZE + sc + dc * step] !== mark) { matches = false; break; }
    if (matches) points++;
  }
  return points;
}
function scoresInsideHotZone(board, index, mark, zone) {
  const zr = Math.floor(zone / 4) * 3, zc = (zone % 4) * 3, row = Math.floor(index / 12), col = index % 12;
  for (const [dr, dc] of DIRECTIONS) for (let offset = -2; offset <= 0; offset++) {
    const sr = row + dr * offset, sc = col + dc * offset, er = sr + dr * 2, ec = sc + dc * 2;
    if (sr < 0 || sr >= 12 || sc < 0 || sc >= 12 || er < 0 || er >= 12 || ec < 0 || ec >= 12) continue;
    let matches = true;
    for (let step = 0; step < 3; step++) {
      const r = sr + dr * step, c = sc + dc * step;
      if (r < zr || r >= zr + 3 || c < zc || c >= zc + 3 || board[r * 12 + c] !== mark) { matches = false; break; }
    }
    if (matches) return true;
  }
  return false;
}
function playableEmptyCount(board, blocked = []) {
  const set = new Set(blocked);
  return board.reduce((count, mark, i) => count + (mark === null && !set.has(i) ? 1 : 0), 0);
}
function revise(state, changes) { return { ...state, ...changes, revision: (state.revision ?? 0) + 1 }; }

export function applyMove(state, seat, cell) {
  if (state.status !== "playing") throw new Error("MATCH_NOT_ACTIVE");
  if (seat !== state.turn) throw new Error("NOT_YOUR_TURN");
  if ((state.mode ?? "classic") === "classic" && (state.moves ?? 0) !== (state.revision ?? 0)) throw new Error("STATE_REVISION_MISMATCH");
  if (!Number.isInteger(cell) || cell < 0 || cell >= BOARD_CELLS) throw new Error("INVALID_CELL");
  if (state.board[cell] !== null) throw new Error("CELL_OCCUPIED");
  if ((state.blockedCells ?? []).includes(cell)) throw new Error("CELL_BLOCKED");
  const board = state.board.slice(); board[cell] = seat;
  const base = pointsForMove(board, cell, seat);
  const previousTotal = state.totalMoves ?? state.moves ?? 0, totalMoves = previousTotal + 1;
  const epoch = Math.floor(previousTotal / 12), zone = epoch % 16, events = [];
  let combo = 0;
  if (base >= 4) { combo = 2; events.push("COMBO x4"); } else if (base >= 2) { combo = 1; events.push("COMBO"); }
  const oldMomentum = seat === "x" ? (state.xMomentum ?? 0) : (state.oMomentum ?? 0);
  const momentumCount = base > 0 ? oldMomentum + 1 : 0;
  const momentum = momentumCount >= 3 ? 2 : momentumCount === 2 ? 1 : 0;
  if (momentum) events.push("MOMENTUM");
  let hot = 0;
  if ((state.hotZoneClaimedEpoch ?? -1) !== epoch && scoresInsideHotZone(board, cell, seat, zone)) { hot = 2; events.push("HOT ZONE"); }
  const blocked = state.blockedCells ?? [], finalClash = playableEmptyCount(board, blocked) <= 12;
  let bonus = combo + momentum + hot;
  if (finalClash && bonus > 0) { bonus++; events.push("FINAL CLASH"); }
  bonus = Math.min(6, bonus);
  const moves = (state.moves ?? 0) + 1, finished = playableEmptyCount(board, blocked) === 0;
  const bonusTurn = state.doubleMoveFor === seat && !finished;
  const penalties = state.scannerPenaltyPlayers ?? [], nextPenalties = penalties.filter((p) => p !== seat);
  const skipRegen = nextPenalties.length < penalties.length;
  const energy = seat === "x" ? (state.xEnergy ?? 2) : (state.oEnergy ?? 2);
  const nextEnergy = skipRegen ? energy : Math.min(6, energy + 1);
  return revise(state, {
    board, moves, totalMoves, status: finished ? "finished" : "playing",
    turn: bonusTurn ? seat : (seat === "x" ? "o" : "x"),
    xScore: (state.xScore ?? 0) + (seat === "x" ? base + bonus : 0),
    oScore: (state.oScore ?? 0) + (seat === "o" ? base + bonus : 0),
    xMomentum: seat === "x" ? momentumCount : (state.xMomentum ?? 0),
    oMomentum: seat === "o" ? momentumCount : (state.oMomentum ?? 0),
    hotZoneClaimedZone: hot ? zone : (state.hotZoneClaimedZone ?? -1),
    hotZoneClaimedEpoch: hot ? epoch : (state.hotZoneClaimedEpoch ?? -1),
    hotZoneClaimedBy: hot ? seat : (state.hotZoneClaimedBy ?? null),
    lastMoveBasePoints: base, lastMoveBonusPoints: bonus, lastMoveEvents: events, lastMove: cell,
    xEnergy: seat === "x" ? nextEnergy : (state.xEnergy ?? 2),
    oEnergy: seat === "o" ? nextEnergy : (state.oEnergy ?? 2),
    scannerPenaltyPlayers: nextPenalties, scannerHints: [],
    doubleMoveFor: bonusTurn ? null : (finished ? null : (state.doubleMoveFor ?? null)),
  });
}

export function applyAbility(state, seat, ability, target = null) {
  if (state.status !== "playing") throw new Error("MATCH_NOT_ACTIVE");
  if (seat !== state.turn) throw new Error("NOT_YOUR_TURN");
  if (state.mode !== "dominion") throw new Error("ABILITIES_NOT_AVAILABLE");
  const cost = ABILITY_COST[ability]; if (!cost) throw new Error("INVALID_ABILITY");
  const energyKey = seat === "x" ? "xEnergy" : "oEnergy", energy = state[energyKey] ?? 2;
  if (energy < cost) throw new Error("NOT_ENOUGH_ENERGY");
  const board = state.board.slice(), protectedCells = [...(state.protectedCells ?? [])], blockedCells = [...(state.blockedCells ?? [])];
  const penalties = [...(state.scannerPenaltyPlayers ?? [])], opponent = seat === "x" ? "o" : "x";
  const common = { [energyKey]: energy - cost, lastMoveBasePoints: 0, lastMoveBonusPoints: 0, lastMoveEvents: [], scannerHints: [] };
  if (ability === "scanner") {
    const hints = [];
    for (let i = 0; i < BOARD_CELLS; i++) if (board[i] === null && !blockedCells.includes(i)) {
      const candidate = board.slice(); candidate[i] = opponent;
      if (pointsForMove(candidate, i, opponent) > 0) hints.push(i);
    }
    if (!penalties.includes(seat)) penalties.push(seat);
    return revise(state, { ...common, scannerHints: hints, scannerPenaltyPlayers: penalties });
  }
  if (ability === "doubleMove") {
    if (state.doubleMoveFor != null) throw new Error("DOUBLE_MOVE_ALREADY_ARMED");
    return revise(state, { ...common, doubleMoveFor: seat, turn: opponent, xMomentum: seat === "x" ? 0 : (state.xMomentum ?? 0), oMomentum: seat === "o" ? 0 : (state.oMomentum ?? 0) });
  }
  if (!Number.isInteger(target) || target < 0 || target >= BOARD_CELLS) throw new Error("INVALID_TARGET");
  if (protectedCells.includes(target) || blockedCells.includes(target)) throw new Error("TARGET_PROTECTED_OR_BLOCKED");
  if ((ability === "erase" || ability === "swap") && board[target] !== opponent) throw new Error("INVALID_TARGET");
  if (ability === "shield" && board[target] !== seat) throw new Error("INVALID_TARGET");
  if (ability === "block" && board[target] !== null) throw new Error("INVALID_TARGET");
  let moves = state.moves ?? 0;
  if (ability === "erase") { board[target] = null; moves--; }
  if (ability === "swap") board[target] = seat;
  if (ability === "shield") protectedCells.push(target);
  if (ability === "block") blockedCells.push(target);
  const finished = playableEmptyCount(board, blockedCells) === 0;
  return revise(state, {
    ...common, board, moves, protectedCells, blockedCells, turn: opponent,
    status: finished ? "finished" : "playing",
    xMomentum: seat === "x" ? 0 : (state.xMomentum ?? 0),
    oMomentum: seat === "o" ? 0 : (state.oMomentum ?? 0),
    doubleMoveFor: finished ? null : (state.doubleMoveFor ?? null),
  });
}
