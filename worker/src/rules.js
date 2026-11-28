export const BOARD_SIZE = 12;
export const BOARD_CELLS = BOARD_SIZE * BOARD_SIZE;

const DIRECTIONS = [
  [0, 1],
  [1, 0],
  [1, 1],
  [1, -1],
];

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
      const startRow = row + dr * offset;
      const startCol = col + dc * offset;
      const endRow = startRow + dr * 2;
      const endCol = startCol + dc * 2;
      if (startRow < 0 || startRow >= BOARD_SIZE ||
          startCol < 0 || startCol >= BOARD_SIZE ||
          endRow < 0 || endRow >= BOARD_SIZE ||
          endCol < 0 || endCol >= BOARD_SIZE) continue;

      let matches = true;
      for (let step = 0; step < 3; step++) {
        if (board[(startRow + dr * step) * BOARD_SIZE + startCol + dc * step] !== mark) {
          matches = false;
          break;
        }
      }
      if (matches) points++;
    }
  }
  return points;
}

export function applyMove(state, seat, cell) {
  if (state.status !== "playing") throw new Error("MATCH_NOT_ACTIVE");
  if (seat !== state.turn) throw new Error("NOT_YOUR_TURN");
  if (state.moves !== state.revision) throw new Error("STATE_REVISION_MISMATCH");
  if (!Number.isInteger(cell) || cell < 0 || cell >= BOARD_CELLS) {
    throw new Error("INVALID_CELL");
  }
  if (state.board[cell] !== null) throw new Error("CELL_OCCUPIED");

  const board = state.board.slice();
  board[cell] = seat;
  const gained = pointsForMove(board, cell, seat);
  const moves = state.moves + 1;
  const finished = moves === BOARD_CELLS;

  return {
    ...state,
    board,
    xScore: state.xScore + (seat === "x" ? gained : 0),
    oScore: state.oScore + (seat === "o" ? gained : 0),
    turn: seat === "x" ? "o" : "x",
    moves,
    revision: state.revision + 1,
    lastMove: cell,
    status: finished ? "finished" : "playing",
  };
}
