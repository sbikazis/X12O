import test from "node:test";
import { readFileSync } from "node:fs";
import assert from "node:assert/strict";
import {
  NEXUS_FORMATS, createNexusClock, beginRoundClock, accrueNexusClock,
  judgeNexusRound, compareNexusTotals, reconnectGraceExpired, disconnectedActiveLoser,
  suddenConvergenceFirstPlayer,
} from "../src/nexus_clock.js";
import { createNexusState } from "../src/nexus_rules.js";

const players = {A: {id: "a", name: "A"}, B: {id: "b", name: "B"}};
const forces = {A: ["VOID", "TIDE"], B: ["NOVA", "LIFE"]};

test("defines all official online formats and clock banks", () => {
  assert.equal(NEXUS_FORMATS.quick_rift.roundMs, 300000);
  assert.equal(NEXUS_FORMATS.standard_nexus.rounds, 3);
  assert.equal(NEXUS_FORMATS.standard_nexus.bankMs, 110000);
  assert.equal(NEXUS_FORMATS.champions_rift.breakMs, 45000);
  assert.equal(NEXUS_FORMATS.endless_convergence.rounds, 0);
  assert.equal(NEXUS_FORMATS.endless_convergence.bankMs, 300000);
  for (const format of Object.values(NEXUS_FORMATS)) {
    assert.equal(format.reconnectGraceMs, 45000);
  }
});

test("reconnect grace expires exactly at the configured deadline", () => {
  const grace = NEXUS_FORMATS.standard_nexus.reconnectGraceMs;
  const disconnectedAt = 10_000;
  assert.equal(reconnectGraceExpired(disconnectedAt, disconnectedAt + grace - 1, grace), false);
  assert.equal(reconnectGraceExpired(disconnectedAt, disconnectedAt + grace, grace), true);
  assert.equal(reconnectGraceExpired(null, disconnectedAt + grace * 2, grace), false);
  assert.equal(disconnectedActiveLoser(disconnectedAt, "A", disconnectedAt + grace - 1, grace), null);
  assert.equal(disconnectedActiveLoser(disconnectedAt, "A", disconnectedAt + grace, grace), "A");
  assert.equal(disconnectedActiveLoser(null, "A", disconnectedAt + grace * 2, grace), null);
});

test("charges only the active player's bank and integrates relay/network control time", () => {
  const state = createNexusState({players, forces});
  const clock = createNexusClock("quick_rift", 1000);
  beginRoundClock(clock, 1000);
  accrueNexusClock(clock, state, 11000);
  assert.equal(clock.banksMs.A, 170000);
  assert.equal(clock.banksMs.B, 180000);
  assert.equal(clock.roundRemainingMs, 290000);
  assert.equal(clock.raw.ownedNodeMs.A, 20000);
  assert.equal(clock.raw.ownedNodeMs.B, 20000);
});

test("central relay control scores only after the opponent completes a response turn", () => {
  const state = createNexusState({players, forces});
  state.nodes.push(
    {id: "a-3", owner: "A", position: [1, -1], shielded: false, overcharged: false},
    {id: "a-4", owner: "A", position: [0, 0], shielded: false, overcharged: false},
  );
  state.completedTurns = {A: 1, B: 0};
  const clock = createNexusClock("quick_rift", 1_000);
  beginRoundClock(clock, 1_000);

  accrueNexusClock(clock, state, 6_000);
  assert.equal(clock.raw.centerRelayMs.A, 0);

  state.completedTurns.B = 1;
  accrueNexusClock(clock, state, 8_000);
  assert.equal(clock.raw.centerRelayMs.A, 2_000);

  state.nodes = state.nodes.filter((node) => node.id !== "a-4");
  accrueNexusClock(clock, state, 9_000);
  assert.equal(clock.centerClaim, null);
});

test("round buzzer clamps elapsed time exactly and never charges beyond the boundary", () => {
  const state = createNexusState({players, forces});
  const clock = createNexusClock("quick_rift", 1_000);
  beginRoundClock(clock, 1_000);
  clock.roundRemainingMs = 1_000;
  clock.banksMs.A = 2_000;
  assert.equal(accrueNexusClock(clock, state, 1_999), 999);
  assert.equal(clock.roundRemainingMs, 1);
  assert.equal(clock.banksMs.A, 1_001);
  assert.equal(accrueNexusClock(clock, state, 2_000), 1);
  assert.equal(clock.roundRemainingMs, 0);
  assert.equal(clock.banksMs.A, 1_000);
  assert.equal(accrueNexusClock(clock, state, 9_000), 0);
  assert.equal(clock.roundRemainingMs, 0);
  assert.equal(clock.banksMs.A, 1_000);
});

test("personal bank reaches zero at the exact millisecond boundary", () => {
  const state = createNexusState({players, forces});
  const clock = createNexusClock("endless_convergence", 5_000);
  beginRoundClock(clock, 5_000);
  clock.banksMs.A = 1_000;
  assert.equal(accrueNexusClock(clock, state, 5_999), 999);
  assert.equal(clock.banksMs.A, 1);
  assert.equal(accrueNexusClock(clock, state, 6_000), 1);
  assert.equal(clock.banksMs.A, 0);
  assert.equal(clock.banksMs.B, 300_000);
});

test("wall-clock rollback cannot move the match clock backwards or double-charge time", () => {
  const state = createNexusState({players, forces});
  const clock = createNexusClock("endless_convergence", 10_000);
  beginRoundClock(clock, 10_000);
  assert.equal(accrueNexusClock(clock, state, 12_000), 2_000);
  assert.equal(accrueNexusClock(clock, state, 11_000), 0);
  assert.equal(clock.lastTickAt, 12_000);
  assert.equal(accrueNexusClock(clock, state, 13_000), 1_000);
  assert.equal(clock.banksMs.A, 297_000);
});

test("judges allocate a 100-point round scorecard and break ties deterministically", () => {
  const clock = createNexusClock("quick_rift", 0);
  beginRoundClock(clock, 0);
  clock.raw.outerRelayMs.A = 100;
  clock.raw.connectedNodeMs.A = 100;
  clock.raw.ownedNodeMs.A = 100;
  clock.raw.centerRelayMs.B = 100;
  const card = judgeNexusRound(clock);
  assert.equal(card.scores.A + card.scores.B, 100);
  assert.equal(card.scores.A > card.scores.B, true);
  assert.equal(compareNexusTotals({A: 50, B: 50}, [card]), "A");
});

test("multi-round judge ties use tactical impact after network integrity", () => {
  const makeCard = (tacticalA, tacticalB) => ({
    raw: {
      outerRelayMs: { A: 10, B: 10 },
      centerRelayMs: { A: 5, B: 5 },
      connectedNodeMs: { A: 20, B: 20 },
      ownedNodeMs: { A: 20, B: 20 },
      tactical: { A: tacticalA, B: tacticalB },
    },
  });
  assert.equal(compareNexusTotals({ A: 150, B: 150 }, [makeCard(4, 2)]), "A");
  assert.equal(compareNexusTotals({ A: 150, B: 150 }, [makeCard(1, 3)]), "B");
  assert.equal(compareNexusTotals({ A: 150, B: 150 }, [makeCard(2, 2)]), "draw");
});

test("judge scorecard treats sub-micro-point differences as a draw", () => {
  const clock = createNexusClock("quick_rift", 0);
  beginRoundClock(clock, 0);
  clock.raw.outerRelayMs.A = 1_000_000;
  clock.raw.outerRelayMs.B = 1_000_000.00001;
  const card = judgeNexusRound(clock);
  assert.ok(Math.abs(card.scores.A - card.scores.B) < 0.000001);
  assert.equal(card.winner, "draw");
});

test("empty categories are split evenly rather than creating a scoring bias", () => {
  const clock = createNexusClock("quick_rift", 0);
  beginRoundClock(clock, 0);
  const card = judgeNexusRound(clock);
  assert.equal(card.scores.A, 50);
  assert.equal(card.scores.B, 50);
});

const sharedScorecards = JSON.parse(readFileSync(
  new URL("../../test/fixtures/nexus_scorecard_vectors.json", import.meta.url),
  "utf8",
));

for (const scenario of sharedScorecards.cases) {
  test(`shared Dart/Worker judge scorecard vector: ${scenario.id}`, () => {
    const clock = createNexusClock("quick_rift", 0);
    beginRoundClock(clock, 0);
    clock.raw = structuredClone(scenario.raw);
    const card = judgeNexusRound(clock);
    assert.ok(Math.abs(card.scores.A - scenario.expected.A) < 0.000001);
    assert.ok(Math.abs(card.scores.B - scenario.expected.B) < 0.000001);
    assert.ok(Math.abs(card.scores.A + card.scores.B - 100) < 0.000001);
    assert.equal(card.winner, scenario.expected.winner);
    assert.equal(
      Object.values(card.breakdown).reduce((sum, category) => sum + category.weight, 0),
      100,
      "category weights must remain a complete 100-point scorecard",
    );
  });
}


test("Sudden Convergence is exactly 60 seconds and does not consume personal banks", async () => {
  const { beginSuddenConvergence, SUDDEN_CONVERGENCE_MS } = await import("../src/nexus_clock.js");
  const clock = createNexusClock("standard_nexus", 10_000);
  beginRoundClock(clock, 10_000);
  const banksBefore = structuredClone(clock.banksMs);
  beginSuddenConvergence(clock, 50_000);
  const state = createNexusState({players, forces});
  assert.equal(SUDDEN_CONVERGENCE_MS, 60_000);
  assert.equal(clock.suddenConvergence.remainingMs, 60_000);
  assert.equal(accrueNexusClock(clock, state, 109_999), 59_999);
  assert.equal(clock.suddenConvergence.remainingMs, 1);
  assert.equal(accrueNexusClock(clock, state, 110_000), 1);
  assert.equal(clock.suddenConvergence.remainingMs, 0);
  assert.deepEqual(clock.banksMs, banksBefore);
});

test("Sudden Convergence judges outer Relays first, then center, ignoring other categories", async () => {
  const { judgeSuddenConvergence } = await import("../src/nexus_clock.js");
  const clock = createNexusClock("standard_nexus", 0);
  beginRoundClock(clock, 0);
  clock.suddenConvergence = { raw: {
    outerRelayMs: { A: 20, B: 10 }, centerRelayMs: { A: 0, B: 100 },
    networkIntegrity: { A: 0, B: 999999 }, tactical: { A: 0, B: 999999 },
  }};
  assert.equal(judgeSuddenConvergence(clock).winner, "A");
  clock.suddenConvergence.raw.outerRelayMs = { A: 10, B: 10 };
  assert.equal(judgeSuddenConvergence(clock).winner, "B");
  clock.suddenConvergence.raw.centerRelayMs = { A: 10, B: 10 };
  assert.equal(judgeSuddenConvergence(clock).winner, "draw");
});


test("Sudden Convergence alternates the first action from the final regular round opener", () => {
  assert.equal(suddenConvergenceFirstPlayer("A"), "B");
  assert.equal(suddenConvergenceFirstPlayer("B"), "A");
  assert.throws(() => suddenConvergenceFirstPlayer("C"), /INVALID_FIRST_PLAYER/);
});


const sharedMatchTiebreaks = JSON.parse(readFileSync(
  new URL("../../test/fixtures/nexus_match_tiebreak_vectors.json", import.meta.url),
  "utf8",
));

for (const scenario of sharedMatchTiebreaks.cases) {
  test(`shared Dart/Worker match tie-break vector: ${scenario.id}`, () => {
    assert.ok(scenario.rounds.length > 0, "each shared match vector must include at least one round");
    const winner = compareNexusTotals(scenario.totals, scenario.rounds);
    assert.equal(winner, scenario.expected);
  });
}

