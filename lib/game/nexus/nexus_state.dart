import 'nexus_types.dart';
import 'nexus_abilities.dart';

class NexusMoveRecord {
  const NexusMoveRecord({
    required this.owner,
    required this.nodeId,
    required this.from,
    required this.to,
    required this.turnNumber,
  });
  final NexusPlayer owner;
  final String nodeId;
  final HexCoord from;
  final HexCoord to;
  final int turnNumber;
}

class NexusDestructionRecord {
  const NexusDestructionRecord({
    required this.owner,
    required this.nodeId,
    required this.position,
    required this.destroyedBy,
    required this.turnNumber,
  });
  final NexusPlayer owner;
  final String nodeId;
  final HexCoord position;
  final NexusPlayer destroyedBy;
  final int turnNumber;
}

class NexusTideLink {
  const NexusTideLink({
    required this.owner,
    required this.nodeId,
    this.connectedNodeId,
    this.connectsToAnchor = false,
  });
  final NexusPlayer owner;
  final String nodeId;
  final String? connectedNodeId;
  final bool connectsToAnchor;
}

class NexusState {
  NexusState({
    required Map<HexCoord, NexusNode> nodes,
    required Map<NexusPlayer, int> energy,
    required Map<NexusPlayer, int> actionPoints,
    required Map<NexusPlayer, int> completedTurns,
    required this.activePlayer,
    this.turnNumber = 1,
    this.nextNodeSequence = 1,
    this.finished = false,
    this.winner,
    this.roundNumber = 1,
    Map<NexusPlayer, Set<NexusForce>>? selectedForces,
    Map<NexusPlayer, Set<NexusForce>>? usedAbilities,
    List<NexusTideLink> tideLinks = const [],
    Set<HexCoord> suppressedRelays = const {},
    Set<HexCoord> crownWardsUsed = const {},
    this.lastMove,
    this.lastDestruction,
  })  : nodes = Map.unmodifiable(nodes),
        energy = Map.unmodifiable(energy),
        actionPoints = Map.unmodifiable(actionPoints),
        completedTurns = Map.unmodifiable(completedTurns),
        selectedForces = Map.unmodifiable({
          for (final player in NexusPlayer.values)
            player: Set<NexusForce>.unmodifiable(
              selectedForces?[player] ?? const <NexusForce>{},
            ),
        }),
        usedAbilities = Map.unmodifiable({
          for (final player in NexusPlayer.values)
            player: Set<NexusForce>.unmodifiable(
              usedAbilities?[player] ?? const <NexusForce>{},
            ),
        }),
        tideLinks = List.unmodifiable(tideLinks),
        suppressedRelays = Set.unmodifiable(suppressedRelays),
        crownWardsUsed = Set.unmodifiable(crownWardsUsed);

  factory NexusState.initial({Map<NexusPlayer, Set<NexusForce>>? selectedForces}) {
    final nodes = <HexCoord, NexusNode>{};
    for (final player in NexusPlayer.values) {
      final positions = NexusBoard.startingNodes[player]!;
      for (var i = 0; i < positions.length; i++) {
        final position = positions[i];
        nodes[position] = NexusNode(
          id: '${player.shortCode.toLowerCase()}-${i + 1}',
          owner: player,
          position: position,
        );
      }
    }
    return NexusState(
      nodes: nodes,
      energy: const {NexusPlayer.alpha: 3, NexusPlayer.beta: 3},
      actionPoints: const {NexusPlayer.alpha: 2, NexusPlayer.beta: 0},
      completedTurns: const {NexusPlayer.alpha: 0, NexusPlayer.beta: 0},
      activePlayer: NexusPlayer.alpha,
      nextNodeSequence: 3,
      selectedForces: selectedForces ?? const {
        NexusPlayer.alpha: {NexusForce.voidForce, NexusForce.tide},
        NexusPlayer.beta: {NexusForce.nova, NexusForce.life},
      },
    );
  }

  final Map<HexCoord, NexusNode> nodes;
  final Map<NexusPlayer, int> energy;
  final Map<NexusPlayer, int> actionPoints;
  final Map<NexusPlayer, int> completedTurns;
  final NexusPlayer activePlayer;
  final int turnNumber;
  final int nextNodeSequence;
  final bool finished;
  final NexusPlayer? winner;
  final int roundNumber;
  final Map<NexusPlayer, Set<NexusForce>> selectedForces;
  final Map<NexusPlayer, Set<NexusForce>> usedAbilities;
  final List<NexusTideLink> tideLinks;
  final Set<HexCoord> suppressedRelays;
  final Set<HexCoord> crownWardsUsed;
  final NexusMoveRecord? lastMove;
  final NexusDestructionRecord? lastDestruction;

  int energyFor(NexusPlayer player) => energy[player] ?? 0;
  int actionPointsFor(NexusPlayer player) => actionPoints[player] ?? 0;
  int completedTurnsFor(NexusPlayer player) => completedTurns[player] ?? 0;
  Set<NexusForce> forcesFor(NexusPlayer player) =>
      selectedForces[player] ?? const {};
  Set<NexusForce> usedForces(NexusPlayer player) =>
      usedAbilities[player] ?? const {};

  NexusState copyWith({
    Map<HexCoord, NexusNode>? nodes,
    Map<NexusPlayer, int>? energy,
    Map<NexusPlayer, int>? actionPoints,
    Map<NexusPlayer, int>? completedTurns,
    NexusPlayer? activePlayer,
    int? turnNumber,
    int? nextNodeSequence,
    bool? finished,
    NexusPlayer? winner,
    int? roundNumber,
    Map<NexusPlayer, Set<NexusForce>>? selectedForces,
    Map<NexusPlayer, Set<NexusForce>>? usedAbilities,
    List<NexusTideLink>? tideLinks,
    Set<HexCoord>? suppressedRelays,
    Set<HexCoord>? crownWardsUsed,
    NexusMoveRecord? lastMove,
    bool clearLastMove = false,
    NexusDestructionRecord? lastDestruction,
    bool clearLastDestruction = false,
  }) => NexusState(
        nodes: nodes ?? this.nodes,
        energy: energy ?? this.energy,
        actionPoints: actionPoints ?? this.actionPoints,
        completedTurns: completedTurns ?? this.completedTurns,
        activePlayer: activePlayer ?? this.activePlayer,
        turnNumber: turnNumber ?? this.turnNumber,
        nextNodeSequence: nextNodeSequence ?? this.nextNodeSequence,
        finished: finished ?? this.finished,
        winner: winner ?? this.winner,
        roundNumber: roundNumber ?? this.roundNumber,
        selectedForces: selectedForces ?? this.selectedForces,
        usedAbilities: usedAbilities ?? this.usedAbilities,
        tideLinks: tideLinks ?? this.tideLinks,
        suppressedRelays: suppressedRelays ?? this.suppressedRelays,
        crownWardsUsed: crownWardsUsed ?? this.crownWardsUsed,
        lastMove: clearLastMove ? null : lastMove ?? this.lastMove,
        lastDestruction: clearLastDestruction
            ? null
            : lastDestruction ?? this.lastDestruction,
      );
}
