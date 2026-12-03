import 'nexus_engine.dart';
import 'nexus_abilities.dart';
import 'nexus_objectives.dart';
import 'nexus_state.dart';
import 'nexus_types.dart';

enum NexusTrialTier { initiation, tactics, mastery }

extension NexusTrialTierInfo on NexusTrialTier {
  String get title => switch (this) {
        NexusTrialTier.initiation => 'INITIATION',
        NexusTrialTier.tactics => 'TACTICAL SYSTEMS',
        NexusTrialTier.mastery => 'NEXUS MASTERY',
      };

  String get subtitle => switch (this) {
        NexusTrialTier.initiation => 'Learn to claim objectives and build formations',
        NexusTrialTier.tactics => 'Break enemy structures and protect your network',
        NexusTrialTier.mastery => 'Complete advanced constellations under pressure',
      };
}

enum NexusTrialObjective {
  relayControl,
  triadFormation,
  bridgeFormation,
  networkDisruption,
  crownFormation,
  voidDisplacement,
  tideReconnection,
  novaOvercharge,
  lifeRestoration,
  chaosSuppression,
  chronosEcho,
}

class NexusTrial {
  const NexusTrial({
    required this.id,
    required this.title,
    required this.brief,
    required this.objectiveText,
    required this.hint,
    required this.debrief,
    required this.tier,
    required this.initialState,
    required this.solution,
    required this.objective,
    this.parActions = 1,
    this.abilitySolution = const [],
  });

  final String id;
  final String title;
  final String brief;
  final String objectiveText;
  final String hint;
  final String debrief;
  final NexusTrialTier tier;
  final NexusState Function() initialState;
  final List<NexusAction> solution;
  final NexusTrialObjective objective;
  final int parActions;
  final List<NexusAbilityAction> abilitySolution;
  bool get isForceTrial => abilitySolution.isNotEmpty;

  bool isComplete(NexusState state) => switch (objective) {
        NexusTrialObjective.relayControl =>
          NexusObjectives.relayControl(state)
              .forPlayer(NexusPlayer.alpha)
              .contains(const HexCoord(2, 0)),
        NexusTrialObjective.triadFormation =>
          NexusObjectives.formations(state)
              .forPlayer(NexusPlayer.alpha)
              .contains(NexusFormation.triad),
        NexusTrialObjective.bridgeFormation =>
          NexusObjectives.formations(state)
              .forPlayer(NexusPlayer.alpha)
              .contains(NexusFormation.bridge),
        NexusTrialObjective.networkDisruption =>
          NexusEngine.connectedNodeIds(state, NexusPlayer.beta).length < 4,
        NexusTrialObjective.crownFormation =>
          NexusObjectives.formations(state)
              .forPlayer(NexusPlayer.alpha)
              .contains(NexusFormation.crown),
        NexusTrialObjective.voidDisplacement =>
          state.nodes[const HexCoord(0, 0)]?.owner == NexusPlayer.beta &&
              !state.nodes.containsKey(const HexCoord(1, 0)),
        NexusTrialObjective.tideReconnection =>
          NexusEngine.connectedNodeIds(state, NexusPlayer.alpha).length == 2,
        NexusTrialObjective.novaOvercharge =>
          state.nodes[const HexCoord(2, 0)]?.overcharged == true,
        NexusTrialObjective.lifeRestoration =>
          state.nodes[const HexCoord(0, 0)]?.id == 'alpha-reborn',
        NexusTrialObjective.chaosSuppression =>
          state.suppressedRelays.contains(const HexCoord(0, 0)),
        NexusTrialObjective.chronosEcho =>
          state.nodes[const HexCoord(2, 0)]?.id == 'alpha-echo' &&
              state.lastMove == null,
      };

  int starsFor({required int actionsUsed, required bool hintUsed}) {
    if (actionsUsed <= parActions && !hintUsed) return 3;
    if (actionsUsed <= parActions + 1) return 2;
    return 1;
  }

  static final List<NexusTrial> all = List.unmodifiable([
    NexusTrial(
      id: 'relay-first-contact',
      title: 'FIRST CONTACT',
      brief: 'Extend your connected network onto an outer Relay.',
      objectiveText: 'DEPLOY onto the highlighted outer Relay at (2, 0).',
      hint: 'Your node at (2, -1) is already connected to your Anchor. The Relay is one hex-step away.',
      debrief: 'Relay control only counts while the occupying node remains connected to your Anchor.',
      tier: NexusTrialTier.initiation,
      initialState: () => NexusEngine.initialState(),
      solution: [NexusAction.deploy(const HexCoord(2, 0))],
      objective: NexusTrialObjective.relayControl,
    ),
    NexusTrial(
      id: 'triad-awakening',
      title: 'TRIAD AWAKENING',
      brief: 'Complete a three-node constellation with one deployment.',
      objectiveText: 'DEPLOY at (3, -2) to complete the TRIAD.',
      hint: 'A TRIAD is three friendly nodes where every pair is adjacent. Look for the empty cell touching both of your starting nodes.',
      debrief: 'The first TRIAD each round grants +1 Energy. Rebuilding it cannot farm another reward.',
      tier: NexusTrialTier.initiation,
      initialState: () => NexusEngine.initialState(),
      solution: [NexusAction.deploy(const HexCoord(3, -2))],
      objective: NexusTrialObjective.triadFormation,
    ),
    NexusTrial(
      id: 'cut-the-thread',
      title: 'CUT THE THREAD',
      brief: 'Sever a bridge node to strand the enemy outpost.',
      objectiveText: 'STRIKE the enemy connector at (-1, 1).',
      hint: 'The far enemy node depends on the connector between it and the Anchor. Remove that single link.',
      debrief: 'A node can remain on the board yet lose all active powers when it is disconnected from its Anchor.',
      tier: NexusTrialTier.tactics,
      initialState: _networkCutState,
      solution: [NexusAction.strike(const HexCoord(-1, 0), const HexCoord(-1, 1))],
      objective: NexusTrialObjective.networkDisruption,
    ),
    NexusTrial(
      id: 'bridge-of-light',
      title: 'BRIDGE OF LIGHT',
      brief: 'Complete a connected route between two Relay sites.',
      objectiveText: 'DEPLOY at (-2, 0) to close the BRIDGE.',
      hint: 'A BRIDGE needs a connected chain of at least four friendly nodes linking two Relay cells. Follow the long route across the centre.',
      debrief: 'Your first BRIDGE each round grants one MOVE with zero Energy cost. The discount is consumed by that MOVE only.',
      tier: NexusTrialTier.tactics,
      initialState: _bridgeState,
      solution: [NexusAction.deploy(const HexCoord(-2, 0))],
      objective: NexusTrialObjective.bridgeFormation,
    ),
    NexusTrial(
      id: 'crown-protocol',
      title: 'CROWN PROTOCOL',
      brief: 'Complete a three-pronged formation around a Relay.',
      objectiveText: 'DEPLOY at (1, 0), then (2, 1) to complete the CROWN around Relay (2, 0).',
      hint: 'The Relay needs friendly nodes on three alternating neighbouring hexes. Build the second prong at (1, 0), then anchor the third at (2, 1).',
      debrief: 'A CROWN is a geometric control formation. It does not require the Relay itself to be occupied.',
      tier: NexusTrialTier.mastery,
      initialState: _crownState,
      solution: [
        NexusAction.deploy(const HexCoord(1, 0)),
        NexusAction.deploy(const HexCoord(2, 1)),
      ],
      objective: NexusTrialObjective.crownFormation,
      parActions: 2,
    ),

    NexusTrial(
      id: 'void-displacement',
      title: 'VOID DISPLACEMENT',
      brief: 'Bend an enemy node away from its relay lane.',
      objectiveText: 'Use VOID to displace the enemy from (1, 0) to (0, 0).',
      hint: 'VOID targets an enemy node adjacent to your connected network, then relocates it to an empty neighboring cell.',
      debrief: 'VOID relocates a threatened enemy node. It does not destroy it.',
      tier: NexusTrialTier.tactics,
      initialState: _voidState,
      solution: [],
      abilitySolution: [NexusAbilityAction(force: NexusForce.voidForce, source: HexCoord(1, 0), target: HexCoord(0, 0))],
      objective: NexusTrialObjective.voidDisplacement,
    ),
    NexusTrial(
      id: 'tide-reconnection',
      title: 'TIDE RECONNECTION',
      brief: 'Restore the severed node to your live network.',
      objectiveText: 'Link the isolated node at (-1, 0) to your connected node at (2, 0).',
      hint: 'TIDE creates a temporary network link between one disconnected friendly node and a connected node or your Anchor.',
      debrief: 'TIDE links are temporary and are cleared at the next round boundary.',
      tier: NexusTrialTier.tactics,
      initialState: _tideState,
      solution: [],
      abilitySolution: [NexusAbilityAction(force: NexusForce.tide, source: HexCoord(-1, 0), target: HexCoord(2, 0))],
      objective: NexusTrialObjective.tideReconnection,
    ),
    NexusTrial(
      id: 'nova-overcharge',
      title: 'NOVA OVERCHARGE',
      brief: 'Turn a connected node into a fortified energy source.',
      objectiveText: 'Overcharge your connected node at (2, 0).',
      hint: 'NOVA costs 2 Energy and grants both a Shield and an Overcharge state to an unshielded connected node.',
      debrief: 'An overcharged node absorbs a strike before it can be destroyed.',
      tier: NexusTrialTier.mastery,
      initialState: _novaState,
      solution: [],
      abilitySolution: [NexusAbilityAction(force: NexusForce.nova, target: HexCoord(2, 0))],
      objective: NexusTrialObjective.novaOvercharge,
    ),
    NexusTrial(
      id: 'life-restoration',
      title: 'LIFE RESTORATION',
      brief: 'Recover a node destroyed during the previous turn.',
      objectiveText: 'Restore the fallen node at (0, 0).',
      hint: 'LIFE is available only on your turn immediately after the opponent destroys one of your nodes. The original cell must be empty.',
      debrief: 'LIFE restores the recorded node identity at its last position and consumes the destruction record.',
      tier: NexusTrialTier.mastery,
      initialState: _lifeState,
      solution: [],
      abilitySolution: [NexusAbilityAction(force: NexusForce.life, target: HexCoord(0, 0))],
      objective: NexusTrialObjective.lifeRestoration,
    ),
    NexusTrial(
      id: 'chaos-silence',
      title: 'CHAOS SILENCE',
      brief: 'Suppress an enemy-controlled Relay before it scores.',
      objectiveText: 'Suppress the central Relay at (0, 0).',
      hint: 'CHAOS targets a connected enemy node occupying a Relay. Suppression removes that Relay from control and scoring for this round.',
      debrief: 'CHAOS suppression resets at the next round boundary; it does not remove the occupying node.',
      tier: NexusTrialTier.mastery,
      initialState: _chaosState,
      solution: [],
      abilitySolution: [NexusAbilityAction(force: NexusForce.chaos, target: HexCoord(0, 0))],
      objective: NexusTrialObjective.chaosSuppression,
    ),
    NexusTrial(
      id: 'chronos-echo',
      title: 'CHRONOS ECHO',
      brief: 'Reverse your most recent displacement.',
      objectiveText: 'Return the node from (1, 0) to its previous cell at (2, 0).',
      hint: 'CHRONOS is available on your next turn after a MOVE. It restores the exact previous position if that cell is still empty.',
      debrief: 'CHRONOS consumes the move record, so the same movement cannot be echoed twice.',
      tier: NexusTrialTier.mastery,
      initialState: _chronosState,
      solution: [],
      abilitySolution: [NexusAbilityAction(force: NexusForce.chronos, source: HexCoord(1, 0), target: HexCoord(2, 0))],
      objective: NexusTrialObjective.chronosEcho,
    ),
  ]);

  static NexusState _forceState({
    required Map<HexCoord, NexusNode> nodes,
    required NexusForce force,
    int turnNumber = 1,
    NexusMoveRecord? lastMove,
    NexusDestructionRecord? lastDestruction,
  }) => NexusState(
    nodes: nodes,
    energy: const {NexusPlayer.alpha: 3, NexusPlayer.beta: 3},
    actionPoints: const {NexusPlayer.alpha: 2, NexusPlayer.beta: 0},
    completedTurns: const {NexusPlayer.alpha: 1, NexusPlayer.beta: 1},
    activePlayer: NexusPlayer.alpha,
    turnNumber: turnNumber,
    selectedForces: {NexusPlayer.alpha: {force}},
    lastMove: lastMove,
    lastDestruction: lastDestruction,
  );

  static NexusState _voidState() => _forceState(force: NexusForce.voidForce, nodes: {
    const HexCoord(2, 0): const NexusNode(id: 'alpha-1', owner: NexusPlayer.alpha, position: HexCoord(2, 0)),
    const HexCoord(1, 0): const NexusNode(id: 'beta-1', owner: NexusPlayer.beta, position: HexCoord(1, 0)),
  });

  static NexusState _tideState() => _forceState(force: NexusForce.tide, nodes: {
    const HexCoord(2, 0): const NexusNode(id: 'alpha-1', owner: NexusPlayer.alpha, position: HexCoord(2, 0)),
    const HexCoord(-1, 0): const NexusNode(id: 'alpha-2', owner: NexusPlayer.alpha, position: HexCoord(-1, 0)),
  });

  static NexusState _novaState() => _forceState(force: NexusForce.nova, nodes: {
    const HexCoord(2, 0): const NexusNode(id: 'alpha-1', owner: NexusPlayer.alpha, position: HexCoord(2, 0)),
  });

  static NexusState _lifeState() => _forceState(force: NexusForce.life, turnNumber: 3, nodes: {
    const HexCoord(2, 0): const NexusNode(id: 'alpha-1', owner: NexusPlayer.alpha, position: HexCoord(2, 0)),
  }, lastDestruction: const NexusDestructionRecord(
    owner: NexusPlayer.alpha, nodeId: 'alpha-reborn', position: HexCoord(0, 0),
    destroyedBy: NexusPlayer.beta, turnNumber: 2,
  ));

  static NexusState _chaosState() => _forceState(force: NexusForce.chaos, nodes: {
    const HexCoord(-2, 0): const NexusNode(id: 'beta-1', owner: NexusPlayer.beta, position: HexCoord(-2, 0)),
    const HexCoord(-1, 0): const NexusNode(id: 'beta-2', owner: NexusPlayer.beta, position: HexCoord(-1, 0)),
    const HexCoord(0, 0): const NexusNode(id: 'beta-3', owner: NexusPlayer.beta, position: HexCoord(0, 0)),
  });

  static NexusState _chronosState() => _forceState(force: NexusForce.chronos, turnNumber: 3, nodes: {
    const HexCoord(1, 0): const NexusNode(id: 'alpha-echo', owner: NexusPlayer.alpha, position: HexCoord(1, 0)),
  }, lastMove: const NexusMoveRecord(
    owner: NexusPlayer.alpha, nodeId: 'alpha-echo', from: HexCoord(2, 0),
    to: HexCoord(1, 0), turnNumber: 1,
  ));

  static NexusState _networkCutState() => NexusState(
        nodes: {
          const HexCoord(2, 0): const NexusNode(
            id: 'a-1', owner: NexusPlayer.alpha, position: HexCoord(2, 0)),
          const HexCoord(1, 0): const NexusNode(
            id: 'a-2', owner: NexusPlayer.alpha, position: HexCoord(1, 0)),
          const HexCoord(0, 0): const NexusNode(
            id: 'a-3', owner: NexusPlayer.alpha, position: HexCoord(0, 0)),
          const HexCoord(-1, 0): const NexusNode(
            id: 'a-4', owner: NexusPlayer.alpha, position: HexCoord(-1, 0)),
          const HexCoord(-3, 1): const NexusNode(
            id: 'b-1', owner: NexusPlayer.beta, position: HexCoord(-3, 1)),
          const HexCoord(-2, 1): const NexusNode(
            id: 'b-2', owner: NexusPlayer.beta, position: HexCoord(-2, 1)),
          const HexCoord(-1, 1): const NexusNode(
            id: 'b-3', owner: NexusPlayer.beta, position: HexCoord(-1, 1)),
          const HexCoord(-1, 2): const NexusNode(
            id: 'b-4', owner: NexusPlayer.beta, position: HexCoord(-1, 2)),
        },
        energy: const {NexusPlayer.alpha: 6, NexusPlayer.beta: 3},
        actionPoints: const {NexusPlayer.alpha: 2, NexusPlayer.beta: 0},
        completedTurns: const {NexusPlayer.alpha: 1, NexusPlayer.beta: 1},
        activePlayer: NexusPlayer.alpha,
      );

  static NexusState _bridgeState() => NexusState(
        nodes: {
          const HexCoord(2, 0): const NexusNode(
            id: 'a-1', owner: NexusPlayer.alpha, position: HexCoord(2, 0)),
          const HexCoord(1, 0): const NexusNode(
            id: 'a-2', owner: NexusPlayer.alpha, position: HexCoord(1, 0)),
          const HexCoord(0, 0): const NexusNode(
            id: 'a-3', owner: NexusPlayer.alpha, position: HexCoord(0, 0)),
          const HexCoord(-1, 0): const NexusNode(
            id: 'a-4', owner: NexusPlayer.alpha, position: HexCoord(-1, 0)),
          const HexCoord(-3, 1): const NexusNode(
            id: 'b-1', owner: NexusPlayer.beta, position: HexCoord(-3, 1)),
          const HexCoord(-2, 1): const NexusNode(
            id: 'b-2', owner: NexusPlayer.beta, position: HexCoord(-2, 1)),
        },
        energy: const {NexusPlayer.alpha: 3, NexusPlayer.beta: 3},
        actionPoints: const {NexusPlayer.alpha: 2, NexusPlayer.beta: 0},
        completedTurns: const {NexusPlayer.alpha: 1, NexusPlayer.beta: 1},
        activePlayer: NexusPlayer.alpha,
      );

  static NexusState _crownState() => NexusState(
        nodes: {
          const HexCoord(3, -1): const NexusNode(
            id: 'a-1', owner: NexusPlayer.alpha, position: HexCoord(3, -1)),
          const HexCoord(2, -1): const NexusNode(
            id: 'a-2', owner: NexusPlayer.alpha, position: HexCoord(2, -1)),
          const HexCoord(-3, 1): const NexusNode(
            id: 'b-1', owner: NexusPlayer.beta, position: HexCoord(-3, 1)),
          const HexCoord(-2, 1): const NexusNode(
            id: 'b-2', owner: NexusPlayer.beta, position: HexCoord(-2, 1)),
        },
        energy: const {NexusPlayer.alpha: 3, NexusPlayer.beta: 3},
        actionPoints: const {NexusPlayer.alpha: 2, NexusPlayer.beta: 0},
        completedTurns: const {NexusPlayer.alpha: 1, NexusPlayer.beta: 1},
        activePlayer: NexusPlayer.alpha,
      );
}

class NexusTrialsProgress {
  NexusTrialsProgress([Map<String, int> bestStars = const {}])
      : bestStars = Map.unmodifiable({
          for (final entry in bestStars.entries)
            entry.key: entry.value.clamp(0, 3).toInt(),
        });

  final Map<String, int> bestStars;

  int starsFor(String trialId) => bestStars[trialId] ?? 0;
  int get totalStars => bestStars.values.fold(0, (sum, stars) => sum + stars);
  int get completedCount => bestStars.values.where((stars) => stars > 0).length;

  bool isUnlocked(NexusTrial trial) {
    final index = NexusTrial.all.indexWhere((item) => item.id == trial.id);
    return index <= 0 ||
        (index > 0 && starsFor(NexusTrial.all[index - 1].id) > 0);
  }

  NexusTrialsProgress record(String trialId, int stars) {
    final updated = Map<String, int>.of(bestStars);
    final current = updated[trialId] ?? 0;
    if (stars > current) updated[trialId] = stars;
    return NexusTrialsProgress(updated);
  }
}
