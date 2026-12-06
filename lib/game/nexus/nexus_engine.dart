import 'nexus_state.dart';
import 'nexus_types.dart';

abstract final class NexusEngine {
  static const maxEnergy = 6;
  static const startingEnergy = 3;
  static const energyPerTurn = 2;
  static const actionsPerTurn = 2;

  static NexusState initialState({
    Map<NexusPlayer, Set<NexusForce>>? selectedForces,
    bool endlessMode = false,
  }) => NexusState.initial(
    selectedForces: selectedForces,
    endlessMode: endlessMode,
  );

  /// Returns the IDs of all nodes connected to [player]'s immutable Anchor.
  static Set<String> connectedNodeIds(
    NexusState state,
    NexusPlayer player,
  ) {
    final anchor = NexusBoard.anchors[player]!;
    final owned = state.nodes.values
        .where((node) => node.owner == player)
        .toList(growable: false);
    final byPosition = {
      for (final node in owned) node.position: node,
    };
    final connected = <String>{};
    final queue = <NexusNode>[];

    for (final neighbor in anchor.neighbors) {
      final node = byPosition[neighbor];
      if (node != null && connected.add(node.id)) {
        queue.add(node);
      }
    }

    for (final link in state.tideLinks.where((link) => link.owner == player && link.connectsToAnchor)) {
      final node = owned.where((candidate) => candidate.id == link.nodeId).firstOrNull;
      if (node != null && connected.add(node.id)) queue.add(node);
    }

    for (var index = 0; index < queue.length; index++) {
      final current = queue[index];
      for (final neighbor in current.position.neighbors) {
        final node = byPosition[neighbor];
        if (node != null && connected.add(node.id)) queue.add(node);
      }
      for (final link in state.tideLinks.where((link) => link.owner == player)) {
        final linkedId = link.nodeId == current.id
            ? link.connectedNodeId
            : link.connectedNodeId == current.id ? link.nodeId : null;
        final linked = linkedId == null
            ? null
            : owned.where((candidate) => candidate.id == linkedId).firstOrNull;
        if (linked != null && connected.add(linked.id)) queue.add(linked);
      }
    }
    return Set.unmodifiable(connected);
  }

  static bool isConnected(
    NexusState state,
    NexusNode node,
  ) =>
      connectedNodeIds(state, node.owner).contains(node.id);

  /// Enumerates every action currently legal for the active player.
  /// The same generator can drive UI affordances and deterministic AI search.
  static List<NexusAction> legalActions(NexusState state) {
    if (state.finished || state.actionPointsFor(state.activePlayer) < 1) {
      return const [];
    }

    final player = state.activePlayer;
    final energy = state.energyFor(player);
    final connected = connectedNodeIds(state, player);
    final actions = <NexusAction>[];

    bool empty(HexCoord cell) =>
        NexusBoard.contains(cell) &&
        !NexusBoard.isAnchor(cell) &&
        !state.nodes.containsKey(cell);

    bool deployable(HexCoord cell) => cell.neighbors.any((neighbor) {
          if (neighbor == NexusBoard.anchors[player]) return true;
          final node = state.nodes[neighbor];
          return node != null &&
              node.owner == player &&
              connected.contains(node.id);
        });

    if (energy >= 1) {
      for (final cell in NexusBoard.cells) {
        if (empty(cell) && deployable(cell)) {
          actions.add(NexusAction.deploy(cell));
        }
      }
    }

    for (final node in state.nodes.values.where((n) => n.owner == player)) {
      if (energy >= 1 && !node.shielded) {
        actions.add(NexusAction.fortify(node.position));
      }

      if (!connected.contains(node.id)) continue;

      if (energy >= 1 || state.bridgeMoveDiscountReady.contains(player)) {
        for (final cell in node.position.neighbors) {
          if (empty(cell)) {
            actions.add(NexusAction.move(node.position, cell));
          }
        }
      }

      if (energy >= 2) {
        for (final cell in node.position.neighbors) {
          final victim = state.nodes[cell];
          if (victim != null && victim.owner != player) {
            actions.add(NexusAction.strike(node.position, cell));
          }
        }
      }
    }

    actions.add(NexusAction.wait());
    return List.unmodifiable(actions);
  }

  static NexusState apply(NexusState state, NexusAction action) {
    if (state.finished) {
      throw const NexusRuleViolation('The match has finished.');
    }

    final player = state.activePlayer;
    final ap = state.actionPointsFor(player);
    if (ap < 1) {
      throw const NexusRuleViolation('No Action Points remain.');
    }

    final target = action.target;
    final source = action.source;
    final cost = switch (action.kind) {
      NexusActionKind.deploy => 1,
      NexusActionKind.move => state.bridgeMoveDiscountReady.contains(player) ? 0 : 1,
      NexusActionKind.strike => 2,
      NexusActionKind.fortify => 1,
      NexusActionKind.wait => 0,
    };
    final currentEnergy = state.energyFor(player);
    if (currentEnergy < cost) {
      throw const NexusRuleViolation('Not enough Energy.');
    }

    final nodes = Map<HexCoord, NexusNode>.of(state.nodes);
    var nextNodeSequence = state.nextNodeSequence;

    switch (action.kind) {
      case NexusActionKind.deploy:
        _requireTarget(target);
        _requireEmpty(state, target!);
        final connected = connectedNodeIds(state, player);
        final canReach = target.neighbors.any((cell) {
          if (cell == NexusBoard.anchors[player]) return true;
          final adjacent = state.nodes[cell];
          return adjacent != null &&
              adjacent.owner == player &&
              connected.contains(adjacent.id);
        });
        if (!canReach) {
          throw const NexusRuleViolation(
            'DEPLOY must be adjacent to your connected network or Anchor.',
          );
        }
        final id = '${player.shortCode.toLowerCase()}-${nextNodeSequence++}';
        nodes[target] = NexusNode(
          id: id,
          owner: player,
          position: target,
        );
        break;

      case NexusActionKind.move:
        _requireTarget(source);
        _requireTarget(target);
        final moving = state.nodes[source];
        if (moving == null || moving.owner != player) {
          throw const NexusRuleViolation(
            'MOVE requires one of your own nodes.',
          );
        }
        if (!connectedNodeIds(state, player).contains(moving.id)) {
          throw const NexusRuleViolation(
            'A disconnected node cannot MOVE.',
          );
        }
        if (!NexusBoard.areAdjacent(source!, target!)) {
          throw const NexusRuleViolation(
            'MOVE destination must be an adjacent cell.',
          );
        }
        _requireEmpty(state, target);
        nodes.remove(source);
        nodes[target] = moving.copyWith(position: target);
        break;

      case NexusActionKind.strike:
        _requireTarget(source);
        _requireTarget(target);
        final attacker = state.nodes[source];
        final victim = state.nodes[target];
        if (attacker == null || attacker.owner != player) {
          throw const NexusRuleViolation(
            'STRIKE requires one of your own attacking nodes.',
          );
        }
        if (!connectedNodeIds(state, player).contains(attacker.id)) {
          throw const NexusRuleViolation(
            'A disconnected node cannot STRIKE.',
          );
        }
        if (victim == null || victim.owner == player) {
          throw const NexusRuleViolation(
            'STRIKE must target an enemy node.',
          );
        }
        if (!NexusBoard.areAdjacent(source!, target!)) {
          throw const NexusRuleViolation(
            'STRIKE target must be adjacent.',
          );
        }
        if (victim.shielded) {
          nodes[target] = victim.copyWith(shielded: false, overcharged: false);
          if (victim.overcharged) {
            // NOVA's overcharge drains one Energy from the attacker.
          }
        } else {
          nodes.remove(target);
          // The latest destroyed piece is eligible for LIFE only during the
          // immediately following opponent turn.
        }
        break;

      case NexusActionKind.fortify:
        _requireTarget(target);
        final node = state.nodes[target];
        if (node == null || node.owner != player) {
          throw const NexusRuleViolation(
            'FORTIFY must target one of your own nodes.',
          );
        }
        if (node.shielded) {
          throw const NexusRuleViolation(
            'A node cannot carry more than one Shield.',
          );
        }
        nodes[target!] = node.copyWith(shielded: true);
        break;

      case NexusActionKind.wait:
        break;
    }

    final overchargePenalty = action.kind == NexusActionKind.strike &&
            state.nodes[target]?.overcharged == true &&
            state.nodes[target]?.shielded == true
        ? 1
        : 0;
    final nextEnergy = Map<NexusPlayer, int>.of(state.energy)
      ..[player] = (currentEnergy - cost - overchargePenalty).clamp(0, maxEnergy).toInt();
    final nextAp = Map<NexusPlayer, int>.of(state.actionPoints)
      ..[player] = ap - 1;

    final movedNode = action.kind == NexusActionKind.move ? state.nodes[source] : null;
    final moveRecord = movedNode == null
        ? null
        : NexusMoveRecord(
            owner: player,
            nodeId: movedNode.id,
            from: source!,
            to: target!,
            turnNumber: state.turnNumber,
          );
    final lastMovesByPlayer = Map<NexusPlayer, NexusMoveRecord>.of(
      state.lastMovesByPlayer,
    );
    if (moveRecord != null) lastMovesByPlayer[player] = moveRecord;
    final destroyedNode = action.kind == NexusActionKind.strike &&
            state.nodes[target] != null &&
            !state.nodes[target]!.shielded
        ? state.nodes[target]
        : null;
    final bridgeDiscounts = Set<NexusPlayer>.of(state.bridgeMoveDiscountReady);
    if (action.kind == NexusActionKind.move) bridgeDiscounts.remove(player);
    final next = state.copyWith(
      nodes: nodes,
      energy: nextEnergy,
      actionPoints: nextAp,
      nextNodeSequence: nextNodeSequence,
      lastMove: moveRecord ?? state.lastMove,
      lastMovesByPlayer: lastMovesByPlayer,
      lastDestruction: destroyedNode == null
          ? state.lastDestruction
          : NexusDestructionRecord(
              owner: destroyedNode.owner,
              nodeId: destroyedNode.id,
              position: destroyedNode.position,
              destroyedBy: player,
              turnNumber: state.turnNumber,
            ),
      bridgeMoveDiscountReady: bridgeDiscounts,
    );

    final rewarded = applyFormationRewards(next, player);
    return nextAp[player] == 0 ? _advanceTurn(rewarded) : rewarded;
  }

  /// Completes an action and advances the turn only when that action
  /// consumed the player's final Action Point.
  static NexusState completeAction(NexusState state) {
    if (state.actionPointsFor(state.activePlayer) == 0) {
      return _advanceTurn(state);
    }
    return state;
  }

  /// Ends the active player's turn early. Unused AP are discarded.
  static NexusState endTurn(NexusState state) {
    if (state.finished) {
      throw const NexusRuleViolation('The match has finished.');
    }
    if (state.actionPointsFor(state.activePlayer) < 1) {
      throw const NexusRuleViolation('The active turn has already ended.');
    }
    return _advanceTurn(state);
  }

  /// Relays whose alternating-neighbour CROWN formation is currently complete.
  static Set<HexCoord> crownRelays(NexusState state, NexusPlayer player) {
    final connected = connectedNodeIds(state, player);
    final positions = {
      for (final node in state.nodes.values)
        if (node.owner == player && connected.contains(node.id)) node.position,
    };
    const directionTriples = [[0, 2, 4], [1, 3, 5]];
    return Set.unmodifiable({
      for (final relay in NexusBoard.relays)
        if (directionTriples.any((directions) {
          final neighbors = relay.neighbors.toList(growable: false);
          return directions.every((index) => positions.contains(neighbors[index]));
        }))
          relay,
    });
  }

  /// Detects formations after a topology-changing action. A VOID action may
  /// complete a formation for the opponent, so callers can include both sides.
  static NexusState applyFormationRewards(
    NexusState state,
    NexusPlayer player, {
    bool includeOpponent = false,
  }) {
    final affectedPlayers = includeOpponent
        ? NexusPlayer.values
        : <NexusPlayer>[player];
    final triadRewarded = Set<NexusPlayer>.of(state.triadRewarded);
    final bridgeRewarded = Set<NexusPlayer>.of(state.bridgeRewarded);
    final bridgeDiscounts = Set<NexusPlayer>.of(state.bridgeMoveDiscountReady);
    final crownProtection = {
      for (final side in NexusPlayer.values)
        side: Set<HexCoord>.of(state.crownProtectedRelays[side] ?? const {}),
    };
    final energy = Map<NexusPlayer, int>.of(state.energy);

    for (final side in affectedPlayers) {
      final connected = connectedNodeIds(state, side);
      final nodes = state.nodes.values
          .where((node) => node.owner == side && connected.contains(node.id))
          .toList(growable: false);
      var hasTriad = false;
      for (var i = 0; i < nodes.length && !hasTriad; i++) {
        for (var j = i + 1; j < nodes.length && !hasTriad; j++) {
          if (!NexusBoard.areAdjacent(nodes[i].position, nodes[j].position)) continue;
          for (var k = j + 1; k < nodes.length; k++) {
            if (NexusBoard.areAdjacent(nodes[i].position, nodes[k].position) &&
                NexusBoard.areAdjacent(nodes[j].position, nodes[k].position)) {
              hasTriad = true;
              break;
            }
          }
        }
      }
      var hasBridge = false;
      final byPosition = {for (final node in nodes) node.position: node};
      final relayNodes = nodes.where((node) => NexusBoard.isRelay(node.position)).toList();
      for (var i = 0; i < relayNodes.length && !hasBridge; i++) {
        for (var j = i + 1; j < relayNodes.length && !hasBridge; j++) {
          final goal = relayNodes[j].position;
          final queue = <(HexCoord, int)>[(relayNodes[i].position, 1)];
          final visited = <HexCoord>{relayNodes[i].position};
          for (var cursor = 0; cursor < queue.length; cursor++) {
            final (position, length) = queue[cursor];
            if (position == goal && length >= 4) {
              hasBridge = true;
              break;
            }
            for (final neighbor in position.neighbors) {
              if (byPosition.containsKey(neighbor) && visited.add(neighbor)) {
                queue.add((neighbor, length + 1));
              }
            }
          }
        }
      }
      if (hasTriad && triadRewarded.add(side)) {
        energy[side] = (state.energyFor(side) + 1).clamp(0, maxEnergy).toInt();
      }
      if (hasBridge && bridgeRewarded.add(side)) bridgeDiscounts.add(side);
      crownProtection[side]!.addAll(crownRelays(state, side));
    }

    final crownProtectionChanged = affectedPlayers.any((side) =>
        crownProtection[side]!.length != state.crownProtectedRelays[side]!.length);
    if (triadRewarded.length == state.triadRewarded.length &&
        bridgeRewarded.length == state.bridgeRewarded.length &&
        !crownProtectionChanged) {
      return state;
    }
    return state.copyWith(
      energy: energy,
      triadRewarded: triadRewarded,
      bridgeRewarded: bridgeRewarded,
      bridgeMoveDiscountReady: bridgeDiscounts,
      crownProtectedRelays: crownProtection,
    );
  }

  static NexusState _advanceTurn(NexusState state) {
    final current = state.activePlayer;
    final nextPlayer = current.opponent;
    final completed = Map<NexusPlayer, int>.of(state.completedTurns)
      ..[current] = state.completedTurnsFor(current) + 1;
    final energy = Map<NexusPlayer, int>.of(state.energy);

    if (completed[nextPlayer]! > 0) {
      energy[nextPlayer] = (state.energyFor(nextPlayer) + energyPerTurn)
          .clamp(0, maxEnergy)
          .toInt();
    }

    // The opening player acts once; the responder gets a full turn to answer
    // that initiative before both sides settle into the standard AP economy.
    final nextActionPoints = completed[nextPlayer] == 0
        ? (completed[current] == 1 ? actionsPerTurn : 1)
        : actionsPerTurn;
    final ap = Map<NexusPlayer, int>.of(state.actionPoints)
      ..[current] = 0
      ..[nextPlayer] = nextActionPoints;

    return state.copyWith(
      energy: energy,
      actionPoints: ap,
      completedTurns: completed,
      activePlayer: nextPlayer,
      turnNumber: state.turnNumber + 1,
      tideLinks: state.tideLinks.where((link) => link.owner != nextPlayer).toList(),
    );
  }

  static void _requireTarget(HexCoord? target) {
    if (target == null || !NexusBoard.contains(target)) {
      throw const NexusRuleViolation('A valid board cell is required.');
    }
  }

  static void _requireEmpty(NexusState state, HexCoord target) {
    if (NexusBoard.isAnchor(target) || state.nodes.containsKey(target)) {
      throw const NexusRuleViolation('The target cell is occupied.');
    }
  }
}
