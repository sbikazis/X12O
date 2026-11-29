export const BOARD_SIZE = 12;
export const BOARD_CELLS = BOARD_SIZE * BOARD_SIZE;

const DIRECTIONS = [[0, 1], [1, 0], [1, 1], [1, -1]];

export function pointsForMove(board, index, mark) {
  if (!Array.isArray(board) || board.length !== BOARD_CELLS ||
      !Number.isInteger(index) || index < 0 || index >= BOARD_CELLS ||
      (mark !== "x" && mark !== "o")) {
    throw new RangeError("Invalid board, cell, or mark.");
  }
  const row = Math.floor(index / BOARD_SIZE);
  const col = index % BOARD_SIZE;
  let points = 0;
  for (const [dr, dc] of DIRECTIONS) {
    for (let offset = -2; offset <= 0; offset++) {
      const sr = row + dr * offset, sc = col + dc * offset;
      const er = sr + dr * 2, ec = sc + dc * 2;
      if (sr < 0 || sr >= BOARD_SIZE || sc < 0 || sc >= BOARD_SIZE ||
          er < 0 || er >= BOARD_SIZE || ec < 0 || ec >= BOARD_SIZE) continue;
      let matches = true;
      for (let step = 0; step < 3; step++) {
        if (board[(sr + dr * step) * BOARD_SIZE + sc + dc * step] !== mark) {
          matches = false;
          break;
        }
      }
      if (matches) points++;
    }
  }
  return points;
}

function scoresInsideHotZone(board, index, mark, zone) {
  const zoneRow = Math.floor(zone / 4) * 3;
  const zoneCol = (zone % 4) * 3;
  const row = Math.floor(index / BOARD_SIZE), col = index % BOARD_SIZE;
  for (const [dr, dc] of DIRECTIONS) {
    for (let offset = -2; offset <= 0; offset++) {
      const sr = row + dr * offset, sc = col + dc * offset;
      const er = sr + dr * 2, ec = sc + dc * 2;
      if (sr < 0 || sr >= BOARD_SIZE || sc < 0 || sc >= BOARD_SIZE ||
          er < 0 || er >= BOARD_SIZE || ec < 0 || ec >= BOARD_SIZE) continue;
      let matches = true;
      for (let step = 0; step < 3; step++) {
        const r = sr + dr * step, c = sc + dc * step;
        if (r < zoneRow || r >= zoneRow + 3 || c < zoneCol || c >= zoneCol + 3 ||
            board[r * BOARD_SIZE + c] !== mark) {
          matches = false;
          break;
        }
      }
      if (matches) return true;
    }
  }
  return false;
}

export function applyMove(state, seat, cell) {
  if (state.status !== "playing") throw new Error("MATCH_NOT_ACTIVE");
  if (seat !== state.turn) throw new Error("NOT_YOUR_TURN");
  if (state.moves !== state.revision) throw new Error("STATE_REVISION_MISMATCH");
  if (!Number.isInteger(cell) || cell < 0 || cell >= BOARD_CELLS) throw new Error("INVALID_CELL");
  if (state.board[cell] !== null) throw new Error("CELL_OCCUPIED");

  const board = state.board.slice();
  board[cell] = seat;
  const base = pointsForMove(board, cell, seat);
  const zoneEpoch = Math.floor(state.moves / 12);
  const zone = zoneEpoch % 16;
  const events = [];
  let combo = 0;
  if (base >= 4) { combo = 2; events.push("COMBO x4"); }
  else if (base >= 2) { combo = 1; events.push("COMBO"); }

  const previousMomentum = seat === "x" ? (state.xMomentum ?? 0) : (state.oMomentum ?? 0);
  const nextMomentum = base > 0 ? previousMomentum + 1 : 0;
  const momentum = nextMomentum >= 3 ? 2 : nextMomentum === 2 ? 1 : 0;
  if (momentum > 0) events.push("MOMENTUM");

  let hotZone = 0;
  if ((state.hotZoneClaimedEpoch ?? -1) !== zoneEpoch && scoresInsideHotZone(board, cell, seat, zone)) {
    hotZone = 2;
    events.push("HOT ZONE");
  }

  const finalClash = board.filter((value) => value === null).length <= 12;
  let bonus = combo + momentum + hotZone;
  if (finalClash && bonus > 0) { bonus += 1; events.push("FINAL CLASH"); }
  bonus = Math.min(6, bonus);

  const moves = state.moves + 1;
  const finished = moves === BOARD_CELLS;
  return {
    ...state,
    board,
    xScore: state.xScore + (seat === "x" ? base + bonus : 0),
    oScore: state.oScore + (seat === "o" ? base + bonus : 0),
    xMomentum: seat === "x" ? nextMomentum : (state.xMomentum ?? 0),
    oMomentum: seat === "o" ? nextMomentum : (state.oMomentum ?? 0),
    hotZoneClaimedZone: hotZone > 0 ? zone : (state.hotZoneClaimedZone ?? -1),
    hotZoneClaimedEpoch: hotZone > 0 ? zoneEpoch : (state.hotZoneClaimedEpoch ?? -1),
    hotZoneClaimedBy: hotZone > 0 ? seat : (state.hotZoneClaimedBy ?? null),
    lastMoveBasePoints: base,
    lastMoveBonusPoints: bonus,
    lastMoveEvents: events,
    turn: seat === "x" ? "o" : "x",
    moves,
    revision: state.revision + 1,
    lastMove: cell,
    status: finished ? "finished" : "playing",
  };
}
