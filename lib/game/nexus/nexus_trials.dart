import 'nexus_engine.dart';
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
      };

  bool isSolution(NexusAction action) => solution.any((candidate) =>
      candidate.kind == action.kind &&
      candidate.source == action.source &&
      candidate.target == action.target);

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
      objectiveText: 'DEPLOY at (2, 1) to complete the CROWN around Relay (2, 0).',
      hint: 'The Relay needs friendly nodes on three alternating neighbouring hexes. Two prongs are already in place.',
      debrief: 'A CROWN is a geometric control formation. It does not require the Relay itself to be occupied.',
      tier: NexusTrialTier.mastery,
      initialState: _crownState,
      solution: [NexusAction.deploy(const HexCoord(2, 1))],
      objective: NexusTrialObjective.crownFormation,
    ),
  ]);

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
          const HexCoord(1, 0): const NexusNode(
            id: 'a-3', owner: NexusPlayer.alpha, position: HexCoord(1, 0)),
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
