import 'nexus_types.dart';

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
  })  : nodes = Map.unmodifiable(nodes),
        energy = Map.unmodifiable(energy),
        actionPoints = Map.unmodifiable(actionPoints),
        completedTurns = Map.unmodifiable(completedTurns);

  factory NexusState.initial() {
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
      energy: const {
        NexusPlayer.alpha: 3,
        NexusPlayer.beta: 3,
      },
      actionPoints: const {
        NexusPlayer.alpha: 2,
        NexusPlayer.beta: 0,
      },
      completedTurns: const {
        NexusPlayer.alpha: 0,
        NexusPlayer.beta: 0,
      },
      activePlayer: NexusPlayer.alpha,
      nextNodeSequence: 3,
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

  int energyFor(NexusPlayer player) => energy[player] ?? 0;

  int actionPointsFor(NexusPlayer player) => actionPoints[player] ?? 0;

  int completedTurnsFor(NexusPlayer player) => completedTurns[player] ?? 0;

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
  }) =>
      NexusState(
        nodes: nodes ?? this.nodes,
        energy: energy ?? this.energy,
        actionPoints: actionPoints ?? this.actionPoints,
        completedTurns: completedTurns ?? this.completedTurns,
        activePlayer: activePlayer ?? this.activePlayer,
        turnNumber: turnNumber ?? this.turnNumber,
        nextNodeSequence: nextNodeSequence ?? this.nextNodeSequence,
        finished: finished ?? this.finished,
        winner: winner ?? this.winner,
      );
}
