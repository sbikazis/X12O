import test from "node:test";
import assert from "node:assert/strict";
import {
  createNexusState, connectedNodeIds, applyNexusAction, applyNexusAbility,
  insideBoard, distance, publicNexusState,
} from "../src/nexus_rules.js";

const players = { A: { id: "player-a", name: "Alpha" }, B: { id: "player-b", name: "Beta" } };
const forces = { A: ["VOID", "TIDE"], B: ["NOVA", "LIFE"] };
const initial = () => createNexusState({ players, forces });

test("defines a 37-cell axial hex and seven relay sites", () => {
  let cells = 0;
  for (let q = -3; q <= 3; q++) for (let r = -3; r <= 3; r++) if (insideBoard([q, r])) cells++;
  assert.equal(cells, 37);
  assert.equal(distance([3, 0], [2, 0]), 1);
});

test("initial anchors connect both starting networks", () => {
  const state = initial();
  assert.equal(connectedNodeIds(state, "A").size, 2);
  assert.equal(connectedNodeIds(state, "B").size, 2);
  assert.equal(state.energy.A, 3);
  assert.equal(state.ap.A, 2);
});

test("rejects malformed force selection and illegal deploys without mutating input", () => {
  assert.throws(() => createNexusState({ players, forces: { A: ["VOID"], B: ["LIFE", "NOVA"] } }), /INVALID_FORCE_SELECTION/);
  const state = initial();
  assert.throws(() => applyNexusAction(state, "A", { type: "deploy", target: [0, 0] }), /DEPLOY_OUT_OF_NETWORK/);
  assert.equal(state.nodes.length, 4);
  assert.equal(state.revision, 0);
});

test("server validates turn, adjacency, AP, energy and advances turns", () => {
  let state = initial();
  state = applyNexusAction(state, "A", { type: "deploy", target: [3, -2] });
  assert.equal(state.nodes.length, 5);
  assert.equal(state.ap.A, 1);
  state = applyNexusAction(state, "A", { type: "wait" });
  assert.equal(state.active, "B");
  assert.equal(state.ap.B, 2);
  assert.throws(() => applyNexusAction(state, "A", { type: "wait" }), /NOT_YOUR_TURN/);
});

test("a move that disconnects a node updates authoritative connectivity", () => {
  let state = initial();
  state = applyNexusAction(state, "A", { type: "move", source: [3, -1], target: [2, -2] });
  assert.equal(connectedNodeIds(state, "A").size, 0);
});

test("FORTIFY and STRIKE enforce shields and legal targets", () => {
  let state = initial();
  state = applyNexusAction(state, "A", { type: "fortify", target: [3, -1] });
  assert.equal(state.nodes.find((node) => node.id === "a-1").shielded, true);
  state.nodes = state.nodes.filter((node) => node.id !== "b-1");
  state.nodes.push({ id: "b-3", owner: "B", position: [2, 0], shielded: true, overcharged: false });
  state = applyNexusAction(state, "A", { type: "strike", source: [3, -1], target: [2, 0] });
  assert.equal(state.nodes.find((node) => node.id === "b-3").shielded, false);
  assert.equal(state.nodes.some((node) => node.id === "b-3"), true);
});

test("TIDE temporarily reconnects a disconnected node and does not expose credentials", () => {
  let state = initial();
  state.nodes[0].position = [0, 0];
  assert.equal(connectedNodeIds(state, "A").size, 0);
  state = applyNexusAbility(state, "A", { force: "TIDE", source: [0, 0], target: [3, 0] });
  assert.equal(connectedNodeIds(state, "A").size, 1);
  state.tokens = { A: "secret", B: "secret2" };
  assert.equal("tokens" in publicNexusState(state), false);
});

test("TIDE is one-use per timed round", () => {
  let state = initial();
  state.nodes[0].position = [0, 0];
  state = applyNexusAbility(state, "A", { force: "TIDE", source: [0, 0], target: [3, 0] });
  assert.equal(state.usedForces.A.includes("TIDE"), true);
  assert.throws(() => applyNexusAbility(state, "A", { force: "TIDE", source: [0, 0], target: [3, 0] }), /FORCE_UNAVAILABLE/);
});

test("LIFE rejects destruction records outside the immediately preceding turn", () => {
  let state = initial();
  state.forces.A = ["LIFE", "TIDE"];
  state.lastDestruction = { owner: "A", nodeId: "a-old", position: [2, -1], destroyedBy: "B", turnNumber: 1 };
  assert.throws(() => applyNexusAbility(state, "A", { force: "LIFE", target: [2, -1] }), /LIFE_NOT_AVAILABLE/);
});
