import test from "node:test";
import { readFileSync } from "node:fs";
import assert from "node:assert/strict";
import {
  NEXUS_FORMATS, createNexusClock, beginRoundClock, accrueNexusClock,
  judgeNexusRound, compareNexusTotals, reconnectGraceExpired, disconnectedActiveLoser,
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
  });
}
