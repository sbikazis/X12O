import test from "node:test";
import assert from "node:assert/strict";
import { BOARD_CELLS, applyMove, pointsForMove } from "../src/rules.js";

function emptyState(overrides = {}) {
  return {
    status: "playing",
    board: Array(BOARD_CELLS).fill(null),
    turn: "x",
    xScore: 0,
    oScore: 0,
    moves: 0,
    revision: 0,
    xMomentum: 0,
    oMomentum: 0,
    hotZoneClaimedZone: -1,
    hotZoneClaimedEpoch: -1,
    lastMove: null,
    ...overrides,
  };
}

test("scores one horizontal three-cell window", () => {
  const board = Array(BOARD_CELLS).fill(null);
  board[60] = "x";
  board[61] = "x";
  board[62] = "x";
  assert.equal(pointsForMove(board, 62, "x"), 1);
});

test("scores overlapping windows in a run of four", () => {
  const board = Array(BOARD_CELLS).fill(null);
  board[60] = "x";
  board[61] = "x";
  board[62] = "x";
  board[63] = "x";
  assert.equal(pointsForMove(board, 62, "x"), 2);
});

test("scores both diagonal directions and independent crossings", () => {
  const board = Array(BOARD_CELLS).fill(null);
  for (const cell of [61, 62, 63, 39, 51, 37, 50, 41, 52]) board[cell] = "x";
  assert.equal(pointsForMove(board, 63, "x"), 4);
});

test("does not wrap rows at board edges", () => {
  const board = Array(BOARD_CELLS).fill(null);
  board[11] = "x";
  board[12] = "x";
  board[13] = "x";
  assert.equal(pointsForMove(board, 13, "x"), 0);
});

test("applies a legal move and increments score, turn and revision", () => {
  const board = Array(BOARD_CELLS).fill(null);
  board[60] = "x";
  board[61] = "x";
  const state = emptyState({ board, moves: 2, revision: 2 });
  const next = applyMove(state, "x", 62);
  assert.equal(next.xScore, 1);
  assert.equal(next.turn, "o");
  assert.equal(next.moves, 3);
  assert.equal(next.revision, 3);
  assert.equal(next.board[62], "x");
});


test("applies Combo bonus when one move completes multiple windows", () => {
  const board = Array(BOARD_CELLS).fill(null);
  for (const cell of [64, 66, 53, 77]) board[cell] = "x";
  const next = applyMove(emptyState({ board, moves: 8, revision: 8, hotZoneClaimedZone: 0 }), "x", 65);
  assert.equal(next.xScore, 3);
  assert.equal(next.lastMoveBasePoints, 2);
  assert.equal(next.lastMoveBonusPoints, 1);
});

test("applies Momentum to the second consecutive scoring turn", () => {
  const board = Array(BOARD_CELLS).fill(null);
  board[0] = "x";
  board[1] = "x";
  const next = applyMove(emptyState({ board, moves: 8, revision: 8, xMomentum: 1, hotZoneClaimedZone: 0, hotZoneClaimedEpoch: 0 }), "x", 2);
  assert.equal(next.xScore, 2);
  assert.equal(next.xMomentum, 2);
  assert.equal(next.lastMoveEvents.includes("MOMENTUM"), true);
});

test("claims the Hot Zone only once", () => {
  const board = Array(BOARD_CELLS).fill(null);
  board[0] = "x";
  board[1] = "x";
  board[12] = "o";
  board[13] = "o";
  const next = applyMove(emptyState({ board, moves: 8, revision: 8 }), "x", 2);
  assert.equal(next.xScore, 3);
  assert.equal(next.hotZoneClaimedZone, 0);
  assert.equal(next.hotZoneClaimedBy, "x");
  assert.equal(next.lastMoveEvents.includes("HOT ZONE"), true);
  const second = applyMove(next, "o", 14);
  assert.equal(second.oScore, 1);
  assert.equal(second.lastMoveBonusPoints, 0);
  assert.equal(second.hotZoneClaimedBy, "x");
});

test("activates Final Clash when twelve playable cells remain", () => {
  const board = Array(BOARD_CELLS).fill("o");
  for (let i = 0; i < 12; i++) board[i] = null;
  board[81] = "x";
  board[82] = "x";
  board[83] = null;
  const next = applyMove(emptyState({ board, moves: 132, revision: 132 }), "x", 83);
  assert.equal(next.xScore, 4);
  assert.equal(next.lastMoveBonusPoints, 3);
  assert.equal(next.lastMoveEvents.includes("FINAL CLASH"), true);
});


test("reclaims a Hot Zone when the 16-zone cycle repeats", () => {
  const board = Array(BOARD_CELLS).fill(null);
  board[0] = "x";
  board[1] = "x";
  const next = applyMove(emptyState({
    board,
    moves: 192,
    revision: 192,
    hotZoneClaimedZone: 0,
    hotZoneClaimedEpoch: 0,
    hotZoneClaimedBy: "o",
  }), "x", 2);
  assert.equal(next.hotZoneClaimedEpoch, 16);
  assert.equal(next.hotZoneClaimedBy, "x");
  assert.equal(next.lastMoveBonusPoints, 2);
});

test("rejects wrong turns, occupied cells, stale revisions and invalid cells", () => {
  assert.throws(() => applyMove(emptyState(), "o", 0), /NOT_YOUR_TURN/);
  const occupied = Array(BOARD_CELLS).fill(null);
  occupied[0] = "x";
  assert.throws(() => applyMove(emptyState({ board: occupied }), "x", 0), /CELL_OCCUPIED/);
  assert.throws(() => applyMove(emptyState({ revision: 3 }), "x", 0), /STATE_REVISION_MISMATCH/);
  assert.throws(() => applyMove(emptyState(), "x", 144), /INVALID_CELL/);
});

test("finishes only when all 144 cells are occupied", () => {
  const board = Array(BOARD_CELLS).fill("x");
  board[143] = null;
  const state = emptyState({ board, moves: 143, revision: 143 });
  const next = applyMove(state, "x", 143);
  assert.equal(next.status, "finished");
  assert.equal(next.moves, 144);
});
