import test from "node:test";
import { readFileSync } from "node:fs";
import assert from "node:assert/strict";
import {
  createNexusState, connectedNodeIds, applyNexusAction, applyNexusAbility, applyNexusForfeit,
  insideBoard, distance, publicNexusState, beginNexusRound, ANCHORS, RELAYS, STARTING_NODES, NEXUS_FORCES,
} from "../src/nexus_rules.js";

const players = { A: { id: "player-a", name: "Alpha" }, B: { id: "player-b", name: "Beta" } };
const forces = { A: ["VOID", "TIDE"], B: ["NOVA", "LIFE"] };
const initial = () => createNexusState({ players, forces });


test("round start matches client turn numbering and preserves pending response and force windows", () => {
  let state = initial();
  state.forces.A = ["LIFE", "CHRONOS"];
  state.energy = { A: 6, B: 3 };
  state.turnNumber = 10;
  state.completedTurns = { A: 5, B: 4 };
  state.lastMove = {
    owner: "A", nodeId: "a-1", from: [3, -2], to: [3, -1], turnNumber: 8,
  };
  state.lastDestruction = {
    owner: "A", nodeId: "a-restored", position: [2, -1],
    destroyedBy: "B", turnNumber: 9,
  };
  state.dominanceClaim = { player: "A", opponentCompletedTurns: 4 };
  state.usedForces = { A: ["LIFE"], B: ["NOVA"] };
  state.suppressedRelays = [[0, 0]];
  state.crownWardsUsed = [[0, 0]];
  state.crownProtectedRelays = { A: [[0, 0]], B: [] };
  state.tideLinks = [{
    owner: "A", nodeId: "a-1", connectedNodeId: null,
    connectsToAnchor: true, createdAtTurn: 9,
  }];
  state.bridgeMoveDiscount = { A: true, B: true };
  state.roundTactical = { A: 2, B: 1 };
  state.roundFormations = { A: ["TRIAD"], B: ["BRIDGE"] };

  const next = beginNexusRound(state, "A");
  assert.equal(next.turnNumber, 10);
  assert.deepEqual(next.ap, { A: 2, B: 0 });
  assert.deepEqual(next.dominanceClaim, state.dominanceClaim);
  assert.deepEqual(next.lastMove, state.lastMove);
  assert.deepEqual(next.lastDestruction, state.lastDestruction);
  assert.deepEqual(next.usedForces, { A: [], B: [] });
  assert.deepEqual(next.suppressedRelays, []);
  assert.deepEqual(next.crownWardsUsed, []);
  assert.deepEqual(next.crownProtectedRelays, { A: [], B: [] });
  assert.deepEqual(next.tideLinks, []);
  assert.deepEqual(next.bridgeMoveDiscount, { A: false, B: false });
  assert.deepEqual(next.roundTactical, { A: 0, B: 0 });
  assert.deepEqual(next.roundFormations, { A: [], B: [] });

  const echo = applyNexusAbility(next, "A", {
    force: "CHRONOS", source: [3, -1], target: [3, -2],
  });
  const restored = applyNexusAbility(echo, "A", {
    force: "LIFE", target: [1, -1],
  });
  assert.ok(restored.nodes.some((node) => node.id === "a-restored" &&
    node.position[0] === 1 && node.position[1] === -1));
});

test("disconnect forfeit outcome awards the match to the connected rival", () => {
  const state = initial();
  const result = applyNexusForfeit(state, "A", "disconnect_forfeit");
  assert.equal(result.status, "finished");
  assert.equal(result.winner, "B");
  assert.equal(result.finishReason, "disconnect_forfeit");
  assert.equal(result.revision, 0);
  assert.throws(() => applyNexusForfeit(initial(), "C", "disconnect_forfeit"), /INVALID_FORFEIT_SEAT/);
});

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
  assert.equal(state.ap.A, 1);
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
  assert.equal(state.ap.A, 0);
  assert.equal(state.active, "B");
  assert.equal(state.ap.B, 2);
  assert.throws(() => applyNexusAction(state, "A", { type: "wait" }), /NOT_YOUR_TURN/);
  state = applyNexusAction(state, "B", { type: "wait" });
  assert.equal(state.active, "B");
  assert.equal(state.ap.B, 1);
  state = applyNexusAction(state, "B", { type: "wait" });
  assert.equal(state.active, "A");
  assert.equal(state.ap.A, 2);
});

test("a move that disconnects a node updates authoritative connectivity", () => {
  let state = initial();
  state = applyNexusAction(state, "A", { type: "move", source: [3, -1], target: [3, -2] });
  assert.equal(connectedNodeIds(state, "A").size, 0);
});

test("FORTIFY and STRIKE enforce shields and legal targets", () => {
  let state = initial();
  state.ap.A = 2;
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

test("TIDE reconnects a disconnected node to an existing connected node", () => {
  let state = initial();
  state.nodes[1].position = [0, 0];
  assert.equal(connectedNodeIds(state, "A").size, 1);
  state = applyNexusAbility(state, "A", {
    force: "TIDE", source: [0, 0], target: [3, -1],
  });
  assert.equal(connectedNodeIds(state, "A").size, 2);
  assert.equal(state.nodes.find((node) => node.id === "a-2").position[0], 0);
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

test("VOID displaces a threatened enemy node and respects shields", () => {
  let state = initial();
  state.nodes[2].position = [2, 0];
  state = applyNexusAbility(state, "A", {force: "VOID", source: [2, 0], target: [1, 0]});
  assert.deepEqual(state.nodes.find((node) => node.id === "b-1").position, [1, 0]);
  let blocked = initial();
  blocked.nodes[2].position = [2, 0];
  blocked.nodes[2].shielded = true;
  blocked = applyNexusAbility(blocked, "A", {force: "VOID", source: [2, 0], target: [1, 0]});
  assert.deepEqual(blocked.nodes.find((node) => node.id === "b-1").position, [2, 0]);
  assert.equal(blocked.nodes.find((node) => node.id === "b-1").shielded, false);
});

test("NOVA overcharges a connected node with a retaliating shield", () => {
  let state = initial();
  state.forces.A = ["NOVA", "TIDE"];
  state = applyNexusAbility(state, "A", {force: "NOVA", target: [3, -1]});
  const node = state.nodes.find((item) => item.id === "a-1");
  assert.equal(node.shielded, true);
  assert.equal(node.overcharged, true);
  assert.equal(state.energy.A, 1);
});

test("LIFE restores a node destroyed during the immediately preceding opponent turn", () => {
  let state = initial();
  state.forces.A = ["LIFE", "TIDE"];
  state.nodes = state.nodes.filter((node) => node.id !== "a-1");
  state.active = "A";
  state.turnNumber = 3;
  state.lastDestruction = {
    owner: "A", nodeId: "a-1", position: [3, -1],
    destroyedBy: "B", turnNumber: 2,
  };
  state = applyNexusAbility(state, "A", {force: "LIFE", target: [3, -1]});
  assert.ok(state.nodes.some((node) => node.id === "a-1" && node.owner === "A"));
  assert.equal(state.lastDestruction, null);
});

test("CHRONOS can echo the player's move from the immediately preceding own turn", () => {
  let state = initial();
  state.ap.A = 2;
  state.forces.A = ["CHRONOS", "TIDE"];
  state = applyNexusAction(state, "A", {type: "move", source: [3, -1], target: [3, -2]});
  state = applyNexusAction(state, "A", {type: "wait"});
  state.ap.B = 2;
  // Simulate a room snapshot written before per-seat move history existed.
  delete state.lastMoves;
  state = applyNexusAction(state, "B", {
    type: "move", source: [-2, 1], target: [-3, 2],
  });
  state = applyNexusAction(state, "B", {type: "wait"});
  assert.equal(state.active, "A");
  assert.equal(state.lastMove.owner, "B");
  assert.equal(state.lastMoves.A.owner, "A");
  state = applyNexusAbility(state, "A", {force: "CHRONOS", source: [3, -2], target: [3, -1]});
  assert.equal(state.nodes.find((node) => node.id === "a-1").position[1], -1);
  assert.equal(state.lastMove.owner, "B");
  assert.equal(state.lastMoves.A, null);
  assert.equal(state.lastMoves.B.owner, "B");
});

test("VOID displacement can complete the opponent TRIAD and award its Energy", () => {
  let state = initial();
  state.forces.A = ["VOID", "TIDE"];
  state.energy = {A: 6, B: 2};
  state.nodes.push(
    {id: "b-link", owner: "B", position: [-1, 1], shielded: false, overcharged: false},
    {id: "b-center", owner: "B", position: [0, 0], shielded: false, overcharged: false},
    {id: "b-other", owner: "B", position: [1, -1], shielded: false, overcharged: false},
    {id: "b-victim", owner: "B", position: [2, 0], shielded: false, overcharged: false},
  );
  state = applyNexusAbility(state, "A", {
    force: "VOID", source: [2, 0], target: [1, 0],
  });
  assert.equal(state.energy.B, 3);
  assert.ok(state.roundFormations.B.includes("TRIAD"));
});

test("VOID displacement can complete the opponent BRIDGE and grant its move", () => {
  let state = initial();
  state.forces.A = ["VOID", "TIDE"];
  state.energy = {A: 6, B: 2};
  state.nodes.push(
    {id: "b-link", owner: "B", position: [-1, 1], shielded: false, overcharged: false},
    {id: "b-center", owner: "B", position: [0, 0], shielded: false, overcharged: false},
    {id: "b-chain-2", owner: "B", position: [0, 1], shielded: false, overcharged: false},
    {id: "b-chain-3", owner: "B", position: [1, 1], shielded: false, overcharged: false},
    {id: "b-victim", owner: "B", position: [1, 0], shielded: false, overcharged: false},
  );
  state = applyNexusAbility(state, "A", {
    force: "VOID", source: [1, 0], target: [2, 0],
  });
  assert.ok(state.roundFormations.B.includes("BRIDGE"));
  assert.equal(state.bridgeMoveDiscount.B, true);
});

test("CROWN protection survives formation break until CHAOS consumes it", () => {
  let state = initial();
  state.completedTurns = { A: 1, B: 1 };
  state.forces.A = ["CHAOS", "TIDE"];
  state.forces.B = ["NOVA", "TIDE"];
  state.active = "B";
  state.turnNumber = 2;
  state.ap = {A: 0, B: 2};
  state.energy = {A: 6, B: 6};
  state.nodes.push(
    {id: "b-link", owner: "B", position: [-1, 1], shielded: false, overcharged: false},
    {id: "b-center", owner: "B", position: [0, 0], shielded: false, overcharged: false},
    {id: "b-left", owner: "B", position: [0, -1], shielded: false, overcharged: false},
  );
  state = applyNexusAction(state, "B", {type: "deploy", target: [1, 0]});
  assert.deepEqual(state.crownProtectedRelays.B, [[0, 0]]);
  state = applyNexusAction(state, "B", {type: "wait"});
  state = applyNexusAction(state, "A", {type: "wait"});
  state = applyNexusAction(state, "A", {type: "wait"});
  state = applyNexusAction(state, "B", {type: "move", source: [0, -1], target: [1, -1]});
  state = applyNexusAction(state, "B", {type: "wait"});
  assert.equal(state.active, "A");
  state = applyNexusAbility(state, "A", {force: "CHAOS", target: [0, 0]});
  assert.deepEqual(state.crownWardsUsed, [[0, 0]]);
  assert.deepEqual(state.suppressedRelays, []);
  state.usedForces.A = state.usedForces.A.filter((force) => force !== "CHAOS");
  state.energy.A = 6;
  state = applyNexusAbility(state, "A", {force: "CHAOS", target: [0, 0]});
  assert.deepEqual(state.suppressedRelays, [[0, 0]]);
});

test("CORE COLLAPSE is adjudicated at the start of a turn when no recovery exists", () => {
  let state = initial();
  state.nodes = state.nodes.filter((node) => node.owner !== "A");
  state.energy.A = 0;
  state.active = "B";
  state.ap.B = 2;
  state = applyNexusAction(state, "B", {type: "wait"});
  state = applyNexusAction(state, "B", {type: "wait"});
  assert.equal(state.active, "A");
  assert.equal(state.status, "finished");
  assert.equal(state.winner, "B");
  assert.equal(state.finishReason, "core_collapse");
});

test("five outer relays without the central Relay do not trigger NEXUS DOMINANCE", () => {
  let state = initial();
  state.ap.A = 2;
  state.nodes = [];
  for (let q = -3; q <= 3; q++) {
    for (let r = -3; r <= 3; r++) {
      const position = [q, r];
      if (!insideBoard(position) || (q === 0 && r === 0) ||
          Object.values(ANCHORS).some((anchor) => anchor[0] === q && anchor[1] === r)) continue;
      state.nodes.push({
        id: "a-ring-" + q + "-" + r, owner: "A", position,
        shielded: false, overcharged: false,
      });
    }
  }
  assert.equal(connectedNodeIds(state, "A").size, state.nodes.length);
  assert.equal(state.nodes.filter((node) =>
    RELAYS.some((relay) => relay[0] === node.position[0] && relay[1] === node.position[1])).length, 6);
  state = applyNexusAction(state, "A", {type: "wait"});
  assert.equal(state.dominanceClaim, null);
  assert.equal(state.status, "playing");
});

test("claims dominance for the non-active player when the previous action creates it", () => {
  let state = initial();
  state.nodes = [];
  for (let q = -3; q <= 3; q++) {
    for (let r = -3; r <= 3; r++) {
      const position = [q, r];
      if (!insideBoard(position) ||
          Object.values(ANCHORS).some((anchor) => anchor[0] === q && anchor[1] === r)) continue;
      state.nodes.push({
        id: `b-dominance-${q}-${r}`, owner: "B", position,
        shielded: false, overcharged: false,
      });
    }
  }
  state.active = "A";
  state.ap.A = 2;
  state.ap.B = 0;
  state = applyNexusAction(state, "A", { type: "wait" });
  assert.equal(state.dominanceClaim?.player, "B");
  assert.equal(state.status, "playing");
});

test("NEXUS DOMINANCE requires holding five connected relays through the opponent's full turn", () => {
  let state = initial();
  state.ap.A = 2;
  const positions = [
    [2, 0], [1, 0], [0, 0], [0, 1], [0, 2],
    [-1, 2], [-2, 2], [-2, 1], [-2, 0],
  ];
  positions.forEach((position, index) => state.nodes.push({
    id: "a-relay-" + index, owner: "A", position, shielded: false, overcharged: false,
  }));
  assert.equal(connectedNodeIds(state, "A").size >= 9, true);
  state = applyNexusAction(state, "A", {type: "wait"});
  assert.equal(state.dominanceClaim.player, "A");
  state = applyNexusAction(state, "A", {type: "wait"});
  assert.equal(state.active, "B");
  state.ap.B = 2;
  state = applyNexusAction(state, "B", {type: "wait"});
  assert.equal(state.status, "playing");
  state = applyNexusAction(state, "B", {type: "wait"});
  assert.equal(state.status, "finished");
  assert.equal(state.winner, "A");
  assert.equal(state.finishReason, "nexus_dominance");
});

test("records tactical impact for shield pressure and node destruction", () => {
  let shielded = initial();
  shielded.nodes[2].position = [2, 0];
  shielded.nodes[2].shielded = true;
  shielded = applyNexusAction(shielded, "A", {
    type: "strike", source: [3, -1], target: [2, 0],
  });
  assert.equal(shielded.roundTactical.A, 0.5);

  let destroyed = initial();
  destroyed.nodes[2].position = [2, 0];
  destroyed = applyNexusAction(destroyed, "A", {
    type: "strike", source: [3, -1], target: [2, 0],
  });
  assert.equal(destroyed.roundTactical.A, 2);
  assert.equal(destroyed.nodes.some((node) => node.id === "b-1"), false);
});


const sharedVectors = JSON.parse(readFileSync(
  new URL("../../test/fixtures/nexus_parity_vectors.json", import.meta.url),
  "utf8",
));


for (const scenario of sharedVectors.actionScenarios ?? []) {
  test(`shared Dart/Worker action vector: ${scenario.id}`, () => {
    let state = initial();
    state.ap.A = 2;
    const setup = scenario.setup ?? {};
    for (const position of setup.positions ?? []) {
      const node = state.nodes.find((item) => item.id === position.id);
      assert.ok(node);
      node.position = position.position;
    }
    for (const flags of setup.nodeFlags ?? []) {
      const node = state.nodes.find((item) => item.id === flags.id);
      assert.ok(node);
      if (flags.shielded !== undefined) node.shielded = flags.shielded;
      if (flags.overcharged !== undefined) node.overcharged = flags.overcharged;
    }
    for (const command of scenario.actions) {
      assert.equal(state.active, command.seat);
      state = applyNexusAction(state, command.seat, {
        type: command.type,
        ...(command.source ? { source: command.source } : {}),
        ...(command.target ? { target: command.target } : {}),
      });
    }
    const expected = scenario.expected;
    for (const seat of ["A", "B"]) {
      assert.equal(state.energy[seat], expected.energy[seat], `energy ${seat}`);
      assert.equal(state.ap[seat], expected.ap[seat], `AP ${seat}`);
      assert.equal(connectedNodeIds(state, seat).size, expected.connected[seat],
        `connected nodes ${seat}`);
    }
    if (expected.node) {
      const node = state.nodes.find((item) => item.id === expected.node.id);
      assert.ok(node);
      assert.deepEqual(node.position, expected.node.position);
      assert.equal(node.shielded, expected.node.shielded);
      assert.equal(node.overcharged, expected.node.overcharged);
    }
    if (expected.destroyedNodeId) {
      assert.equal(state.nodes.some((item) => item.id === expected.destroyedNodeId), false);
    }
    if (expected.lastDestruction) {
      assert.deepEqual(state.lastDestruction, expected.lastDestruction);
    }
  });
}

test("shared force vectors cover every NEXUS force exactly once", () => {
  const forces = new Set(sharedVectors.abilityScenarios.map((scenario) =>
    scenario.abilities[0].force,
  ));
  assert.deepEqual([...forces].sort(), [...NEXUS_FORCES].sort());
});

test("shared Dart/Worker vectors: board geometry matches the GDD fixture", () => {
  const cells = [];
  for (let q = -3; q <= 3; q++) {
    for (let r = -3; r <= 3; r++) {
      if (insideBoard([q, r])) cells.push([q, r]);
    }
  }
  assert.equal(cells.length, sharedVectors.geometry.cellCount);
  assert.equal(RELAYS.length, sharedVectors.geometry.relayCount);
  for (const seat of ["A", "B"]) {
    assert.deepEqual(ANCHORS[seat], sharedVectors.geometry.anchors[seat]);
    assert.deepEqual(STARTING_NODES[seat], sharedVectors.geometry.startingNodes[seat]);
  }
});

for (const scenario of sharedVectors.scenarios) {
  test(`shared Dart/Worker vector: ${scenario.id}`, () => {
    let state = initial();
    for (const command of scenario.actions) {
      assert.equal(state.active, command.seat);
      state = applyNexusAction(state, command.seat, {
        type: command.type,
        ...(command.source ? { source: command.source } : {}),
        ...(command.target ? { target: command.target } : {}),
      });
    }
    const expected = scenario.expected;
    assert.equal(state.nodes.length, expected.nodeCount);
    assert.equal(state.active, expected.active);
    assert.equal(state.turnNumber, expected.turnNumber);
    for (const seat of ["A", "B"]) {
      assert.equal(state.energy[seat], expected.energy[seat], `energy ${seat}`);
      assert.equal(state.ap[seat], expected.ap[seat], `AP ${seat}`);
      assert.equal(state.completedTurns[seat], expected.completedTurns[seat],
        `completed turns ${seat}`);
      assert.equal(connectedNodeIds(state, seat).size, expected.connected[seat],
        `connected nodes ${seat}`);
    }
  });
}


for (const scenario of sharedVectors.abilityScenarios ?? []) {
  test(`shared Dart/Worker ability vector: ${scenario.id}`, () => {
    let state = createNexusState({
      players,
      forces: scenario.forces,
    });
    state.ap.A = 2;
    const setup = scenario.setup ?? {};
    for (const position of setup.positions ?? []) {
      const node = state.nodes.find((item) => item.id === position.id);
      assert.ok(node, `setup node ${position.id} exists`);
      node.position = position.position;
    }
    if (setup.turnNumber !== undefined) state.turnNumber = setup.turnNumber;
    if (setup.crownProtectedRelays) {
      state.crownProtectedRelays = { A: [], B: [] };
      for (const seat of ["A", "B"]) {
        state.crownProtectedRelays[seat] = structuredClone(setup.crownProtectedRelays[seat] ?? []);
      }
    }
    if (setup.lastDestruction) state.lastDestruction = structuredClone(setup.lastDestruction);
    if (setup.lastMove) state.lastMove = structuredClone(setup.lastMove);
    for (const command of scenario.abilities) {
      assert.equal(state.active, command.seat);
      state = applyNexusAbility(state, command.seat, {
        force: command.force,
        ...(command.source ? { source: command.source } : {}),
        target: command.target,
      });
    }
    const expected = scenario.expected;
    for (const seat of ["A", "B"]) {
      assert.equal(state.energy[seat], expected.energy[seat], `energy ${seat}`);
      assert.equal(state.ap[seat], expected.ap[seat], `AP ${seat}`);
      assert.equal(connectedNodeIds(state, seat).size, expected.connected[seat],
        `connected nodes ${seat}`);
      assert.deepEqual([...state.usedForces[seat]].sort(),
        [...expected.usedForces[seat]].sort(), `used forces ${seat}`);
    }
    const expectedNode = expected.node;
    const node = state.nodes.find((item) => item.id === expectedNode.id);
    assert.ok(node);
    assert.equal(node.shielded, expectedNode.shielded);
    assert.equal(node.overcharged, expectedNode.overcharged);
    if (expectedNode.position) assert.deepEqual(node.position, expectedNode.position);
    if (expected.suppressedRelays) {
      assert.deepEqual(state.suppressedRelays, expected.suppressedRelays);
    }
    if (expected.crownWardsUsed) {
      assert.deepEqual(state.crownWardsUsed, expected.crownWardsUsed);
    }
  });
}


test("TRIAD grants one Energy the first time it is completed in a round", () => {
  let state = initial();
  state.energy.A = 2;
  state = applyNexusAction(state, "A", { type: "deploy", target: [3, -2] });
  assert.equal(state.energy.A, 2, "deploy spends one Energy and TRIAD refunds one");
  assert.ok(state.roundFormations.A.includes("TRIAD"));
});

test("BRIDGE grants a one-use free-Energy MOVE without refunding other actions", () => {
  let state = initial();
  state.ap.A = 2;
  const alpha = state.nodes.filter((node) => node.owner === "A");
  alpha[0].position = [2, 0];
  alpha[1].position = [1, 0];
  state.nodes.push(
    { id: "a-3", owner: "A", position: [0, 1], shielded: false, overcharged: false },
    { id: "a-4", owner: "A", position: [0, 2], shielded: false, overcharged: false },
  );
  // CHAOS suppression removes Relay control credit, not formation geometry.
  state.suppressedRelays = [[2, 0]];

  state = applyNexusAction(state, "A", { type: "wait" });
  assert.ok(state.roundFormations.A.includes("BRIDGE"));
  assert.equal(state.bridgeMoveDiscount.A, true);
  const before = state.energy.A;
  state = applyNexusAction(state, "A", {
    type: "move", source: [0, 2], target: [1, 2],
  });
  assert.equal(state.energy.A, before);
  assert.equal(state.bridgeMoveDiscount.A, false);
  assert.equal(state.nodes.find((node) => node.id === "a-4").position[0], 1);
});


test("TRIAD reward cannot be farmed again after the formation is rebuilt in the same round", () => {
  let state = initial();
  state.ap.A = 2;
  state.energy.A = 2;
  state = applyNexusAction(state, "A", { type: "deploy", target: [3, -2] });
  assert.equal(state.energy.A, 2);
  state.nodes = state.nodes.filter((node) => node.position[0] !== 3 || node.position[1] !== -2);
  state = applyNexusAction(state, "A", { type: "deploy", target: [3, -2] });
  assert.equal(state.energy.A, 1);
  assert.equal(state.roundFormations.A.filter((item) => item === "TRIAD").length, 1);
});


for (const scenario of sharedVectors.formationScenarios ?? []) {
  test(`shared Dart/Worker formation vector: ${scenario.id}`, () => {
    let state = initial();
    state.nodes = scenario.nodes.map((node) => ({
      id: node.id,
      owner: node.owner,
      position: [...node.position],
      shielded: false,
      overcharged: false,
    }));
    state = applyNexusAction(state, "A", { type: "wait" });
    const expected = scenario.expected;
    for (const seat of ["A", "B"]) {
      assert.deepEqual(
        [...state.roundFormations[seat]].sort(),
        [...expected.formations[seat]].sort(),
        `formation geometry ${seat}`,
      );
      assert.equal(state.energy[seat], expected.energy[seat],
        `formation Energy reward ${seat}`);
      assert.equal(state.bridgeMoveDiscount[seat], expected.bridgeDiscount[seat],
        `BRIDGE discount ${seat}`);
      assert.deepEqual(state.crownProtectedRelays[seat], expected.crownProtectedRelays[seat],
        `CROWN protection ${seat}`);
    }
  });
}
