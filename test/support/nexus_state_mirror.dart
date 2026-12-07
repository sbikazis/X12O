import 'package:x12o/game/nexus/nexus_state.dart';
import 'package:x12o/game/nexus/nexus_types.dart';

HexCoord _rotateCell(HexCoord cell) => HexCoord(-cell.q, -cell.r);

NexusPlayer _swapPlayer(NexusPlayer player) => player.opponent;

NexusState mirrorAndSwapNexusState(NexusState state) {
  final nodes = <HexCoord, NexusNode>{};
  final mirroredIds = <String, String>{};
  for (final node in state.nodes.values) {
    final owner = _swapPlayer(node.owner);
    // Keep the original global sequence suffix. Engine-created IDs share one
    // match-wide counter; per-player renumbering can collide with the retained
    // nextNodeSequence when the mirrored state accepts its next deployment.
    final id = '${owner.shortCode.toLowerCase()}${node.id.substring(1)}';
    final position = _rotateCell(node.position);
    mirroredIds[node.id] = id;
    nodes[position] = NexusNode(
      id: id,
      owner: owner,
      position: position,
      shielded: node.shielded,
      overcharged: node.overcharged,
    );
  }
  return NexusState(
    nodes: nodes,
    energy: {
      for (final player in NexusPlayer.values)
        _swapPlayer(player): state.energyFor(player),
    },
    actionPoints: {
      for (final player in NexusPlayer.values)
        _swapPlayer(player): state.actionPointsFor(player),
    },
    completedTurns: {
      for (final player in NexusPlayer.values)
        _swapPlayer(player): state.completedTurnsFor(player),
    },
    activePlayer: _swapPlayer(state.activePlayer),
    turnNumber: state.turnNumber,
    nextNodeSequence: state.nextNodeSequence,
    finished: state.finished,
    winner: state.winner == null ? null : _swapPlayer(state.winner!),
    roundNumber: state.roundNumber,
    endlessMode: state.endlessMode,
    selectedForces: {
      for (final player in NexusPlayer.values)
        _swapPlayer(player): state.forcesFor(player),
    },
    usedAbilities: {
      for (final player in NexusPlayer.values)
        _swapPlayer(player): state.usedForces(player),
    },
    abilityLastUsedTurn: {
      for (final player in NexusPlayer.values)
        _swapPlayer(player): state.abilityLastUsedTurn[player] ?? const {},
    },
    tideLinks: state.tideLinks.map((link) => NexusTideLink(
      owner: _swapPlayer(link.owner),
      nodeId: mirroredIds[link.nodeId] ?? link.nodeId,
      connectedNodeId: link.connectedNodeId == null
          ? null
          : mirroredIds[link.connectedNodeId] ?? link.connectedNodeId,
      connectsToAnchor: link.connectsToAnchor,
    )).toList(),
    suppressedRelays: state.suppressedRelays.map(_rotateCell).toSet(),
    crownWardsUsed: state.crownWardsUsed.map(_rotateCell).toSet(),
    crownProtectedRelays: {
      for (final player in NexusPlayer.values)
        _swapPlayer(player):
            state.crownProtectedRelays[player]!.map(_rotateCell).toSet(),
    },
    triadRewarded: state.triadRewarded.map(_swapPlayer).toSet(),
    bridgeRewarded: state.bridgeRewarded.map(_swapPlayer).toSet(),
    bridgeMoveDiscountReady: state.bridgeMoveDiscountReady.map(_swapPlayer).toSet(),
    lastMove: state.lastMove == null ? null : NexusMoveRecord(
      owner: _swapPlayer(state.lastMove!.owner),
      nodeId: mirroredIds[state.lastMove!.nodeId] ?? state.lastMove!.nodeId,
      from: _rotateCell(state.lastMove!.from),
      to: _rotateCell(state.lastMove!.to),
      turnNumber: state.lastMove!.turnNumber,
    ),
    lastMovesByPlayer: {
      for (final entry in state.lastMovesByPlayer.entries)
        _swapPlayer(entry.key): NexusMoveRecord(
          owner: _swapPlayer(entry.value.owner),
          nodeId: mirroredIds[entry.value.nodeId] ?? entry.value.nodeId,
          from: _rotateCell(entry.value.from),
          to: _rotateCell(entry.value.to),
          turnNumber: entry.value.turnNumber,
        ),
    },
    lastDestruction: state.lastDestruction == null ? null : NexusDestructionRecord(
      owner: _swapPlayer(state.lastDestruction!.owner),
      nodeId: mirroredIds[state.lastDestruction!.nodeId] ??
          state.lastDestruction!.nodeId,
      position: _rotateCell(state.lastDestruction!.position),
      destroyedBy: _swapPlayer(state.lastDestruction!.destroyedBy),
      turnNumber: state.lastDestruction!.turnNumber,
    ),
  );


}
