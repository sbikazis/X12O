import 'nexus_engine.dart';
import 'nexus_state.dart';
import 'nexus_types.dart';

class NexusAbilityAction {
  const NexusAbilityAction({
    required this.force,
    this.source,
    required this.target,
  });
  final NexusForce force;
  final HexCoord? source;
  final HexCoord target;
}

abstract final class NexusAbilityEngine {
  static List<NexusAbilityAction> legalActions(NexusState state) {
    if (state.finished || state.actionPointsFor(state.activePlayer) < 1) {
      return const [];
    }
    final player = state.activePlayer;
    final energy = state.energyFor(player);
    final ownConnected = NexusEngine.connectedNodeIds(state, player);
    final enemyConnected = NexusEngine.connectedNodeIds(state, player.opponent);
    final actions = <NexusAbilityAction>[];

    bool empty(HexCoord cell) => NexusBoard.contains(cell) &&
        !NexusBoard.isAnchor(cell) && !state.nodes.containsKey(cell);
    bool available(NexusForce force) {
      if (!state.forcesFor(player).contains(force) ||
          energy < force.energyCost) {
        return false;
      }
      if (!state.endlessMode) {
        return !state.usedForces(player).contains(force);
      }
      final lastUsed = state.abilityLastUsedTurn[player]?[force];
      return lastUsed == null ||
          state.completedTurnsFor(player) - lastUsed >= 10;
    }

    for (final force in NexusForce.values) {
      if (!available(force)) continue;
      switch (force) {
        case NexusForce.voidForce:
          for (final enemy in state.nodes.values.where((n) => n.owner == player.opponent)) {
            final threatened = state.nodes.values.any((n) =>
                n.owner == player && ownConnected.contains(n.id) &&
                NexusBoard.areAdjacent(n.position, enemy.position));
            if (!threatened) continue;
            for (final destination in enemy.position.neighbors) {
              if (empty(destination)) {
                actions.add(NexusAbilityAction(
                  force: force, source: enemy.position, target: destination));
              }
            }
          }
          break;
        case NexusForce.tide:
          for (final disconnected in state.nodes.values.where((n) =>
              n.owner == player && !ownConnected.contains(n.id))) {
            for (final connected in state.nodes.values.where((n) =>
                n.owner == player && ownConnected.contains(n.id))) {
              actions.add(NexusAbilityAction(
                force: force, source: disconnected.position, target: connected.position));
            }
            actions.add(NexusAbilityAction(
              force: force, source: disconnected.position,
              target: NexusBoard.anchors[player]!));
          }
          break;
        case NexusForce.nova:
          for (final node in state.nodes.values.where((n) =>
              n.owner == player && ownConnected.contains(n.id) && !n.shielded)) {
            actions.add(NexusAbilityAction(force: force, target: node.position));
          }
          break;
        case NexusForce.life:
          final record = state.lastDestruction;
          if (record != null && record.owner == player &&
              record.destroyedBy == player.opponent &&
              record.turnNumber == state.turnNumber - 1) {
            if (empty(record.position)) {
              actions.add(NexusAbilityAction(force: force, target: record.position));
            } else {
              for (final cell in record.position.neighbors.where(empty)) {
                actions.add(NexusAbilityAction(force: force, target: cell));
              }
            }
          }
          break;
        case NexusForce.chaos:
          for (final relay in NexusBoard.relays) {
            final node = state.nodes[relay];
            if (node != null && node.owner == player.opponent &&
                enemyConnected.contains(node.id) &&
                !state.suppressedRelays.contains(relay)) {
              actions.add(NexusAbilityAction(force: force, target: relay));
            }
          }
          break;
        case NexusForce.chronos:
          final record = state.lastMoveFor(player);
          if (record != null &&
              record.turnNumber == state.turnNumber - 2 &&
              state.nodes[record.to]?.id == record.nodeId && empty(record.from)) {
            actions.add(NexusAbilityAction(
              force: force, source: record.to, target: record.from));
          }
          break;
      }
    }
    return List.unmodifiable(actions);
  }

  static NexusState apply(NexusState state, NexusAbilityAction action) {
    final player = state.activePlayer;
    if (state.finished) throw const NexusRuleViolation('The match has finished.');
    if (state.actionPointsFor(player) < 1) {
      throw const NexusRuleViolation('No Action Points remain.');
    }
    final lastUsedTurn = state.abilityLastUsedTurn[player]?[action.force];
    final cooldownActive = state.endlessMode
        ? lastUsedTurn != null &&
            state.completedTurnsFor(player) - lastUsedTurn < 10
        : state.usedForces(player).contains(action.force);
    if (!state.forcesFor(player).contains(action.force) || cooldownActive) {
      throw const NexusRuleViolation('This force is not available or is still cooling down.');
    }
    if (state.energyFor(player) < action.force.energyCost) {
      throw const NexusRuleViolation('Not enough Energy.');
    }
    final legal = legalActions(state).any((candidate) =>
        candidate.force == action.force &&
        candidate.source == action.source &&
        candidate.target == action.target);
    if (!legal) throw const NexusRuleViolation('Illegal force target or timing.');

    final nodes = Map<HexCoord, NexusNode>.of(state.nodes);
    final energy = Map<NexusPlayer, int>.of(state.energy)
      ..[player] = state.energyFor(player) - action.force.energyCost;
    final ap = Map<NexusPlayer, int>.of(state.actionPoints)
      ..[player] = state.actionPointsFor(player) - 1;
    final used = {
      for (final p in NexusPlayer.values) p: Set<NexusForce>.of(state.usedForces(p)),
    }..[player]!.add(action.force);
    final lastUsed = {
      for (final p in NexusPlayer.values)
        p: Map<NexusForce, int>.of(state.abilityLastUsedTurn[p] ?? const {}),
    };
    lastUsed[player]![action.force] = state.completedTurnsFor(player);
    var links = List<NexusTideLink>.of(state.tideLinks);
    var suppressed = Set<HexCoord>.of(state.suppressedRelays);
    var wards = Set<HexCoord>.of(state.crownWardsUsed);
    var lastMove = state.lastMove;
    final lastMovesByPlayer = Map<NexusPlayer, NexusMoveRecord>.of(
      state.lastMovesByPlayer,
    );
    var lastDestruction = state.lastDestruction;

    switch (action.force) {
      case NexusForce.voidForce:
        final victim = nodes.remove(action.source);
        if (victim == null) throw const NexusRuleViolation('VOID target no longer exists.');
        if (victim.shielded) {
          nodes[action.source!] = victim.copyWith(shielded: false, overcharged: false);
          if (victim.overcharged) {
            energy[player] = (energy[player]! - 1).clamp(0, NexusEngine.maxEnergy).toInt();
          }
        } else {
          nodes[action.target] = victim.copyWith(position: action.target);
        }
        break;
      case NexusForce.tide:
        final disconnected = state.nodes[action.source]!;
        final endpoint = state.nodes[action.target];
        links.removeWhere((link) => link.nodeId == disconnected.id);
        links.add(NexusTideLink(
          owner: player,
          nodeId: disconnected.id,
          connectedNodeId: endpoint?.id,
          connectsToAnchor: action.target == NexusBoard.anchors[player],
        ));
        break;
      case NexusForce.nova:
        final node = nodes[action.target]!;
        nodes[action.target] = node.copyWith(shielded: true, overcharged: true);
        break;
      case NexusForce.life:
        final record = state.lastDestruction!;
        nodes[action.target] = NexusNode(
          id: record.nodeId, owner: player, position: action.target);
        lastDestruction = null;
        break;
      case NexusForce.chaos:
        final protectedRelays =
            state.crownProtectedRelays[player.opponent] ?? const <HexCoord>{};
        if (protectedRelays.contains(action.target) && !wards.contains(action.target)) {
          wards.add(action.target);
        } else {
          suppressed.add(action.target);
        }
        break;
      case NexusForce.chronos:
        final record = state.lastMoveFor(player)!;
        final moved = nodes.remove(action.source)!;
        nodes[action.target] = moved.copyWith(position: action.target);
        lastMovesByPlayer.remove(player);
        if (lastMove?.owner == player &&
            lastMove?.nodeId == record.nodeId &&
            lastMove?.turnNumber == record.turnNumber) {
          lastMove = null;
        }
        break;
    }

    final next = state.copyWith(
      nodes: nodes,
      energy: energy,
      actionPoints: ap,
      usedAbilities: used,
      abilityLastUsedTurn: lastUsed,
      tideLinks: links,
      suppressedRelays: suppressed,
      crownWardsUsed: wards,
      lastMove: lastMove,
      clearLastMove: lastMove == null,
      lastMovesByPlayer: lastMovesByPlayer,
      lastDestruction: lastDestruction,
      clearLastDestruction: lastDestruction == null,
    );
    return NexusEngine.completeAction(
      NexusEngine.applyFormationRewards(
        next,
        player,
        includeOpponent: action.force == NexusForce.voidForce,
      ),
    );
  }

  /// Starts a new timed round: force cooldowns, suppression and temporary
  /// constellation wards reset together at the authoritative round boundary.
  static NexusState beginNextRound(NexusState state) => state.copyWith(
    roundNumber: state.roundNumber + 1,
    usedAbilities: {for (final p in NexusPlayer.values) p: <NexusForce>{}},
    suppressedRelays: const {},
    crownWardsUsed: const {},
    crownProtectedRelays: const {
      NexusPlayer.alpha: <HexCoord>{},
      NexusPlayer.beta: <HexCoord>{},
    },
    triadRewarded: const {},
    bridgeRewarded: const {},
    bridgeMoveDiscountReady: const {},
    tideLinks: const [],
  );
}
