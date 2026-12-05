import 'nexus_engine.dart';
import 'nexus_abilities.dart';
import 'nexus_objectives.dart';
import 'nexus_state.dart';
import 'nexus_types.dart';

enum NexusAiPersona {
  balanced,
  architect,
  conqueror,
  disruptor,
  warden;

  String get label => switch (this) {
    balanced => 'BALANCED',
    architect => 'ARCHITECT',
    conqueror => 'CONQUEROR',
    disruptor => 'DISRUPTOR',
    warden => 'WARDEN',
  };
}

enum NexusAiDifficulty {
  initiate,
  strategist,
  commander,
  nexus;

  String get label => switch (this) {
    initiate => 'INITIATE',
    strategist => 'STRATEGIST',
    commander => 'COMMANDER',
    nexus => 'NEXUS',
  };

  int get searchDepth => switch (this) {
    initiate || strategist => 0,
    commander => 1,
    nexus => 2,
  };

  int get beamWidth => switch (this) {
    initiate => 4,
    strategist => 6,
    commander => 7,
    nexus => 8,
  };

  double get abilityThreshold => switch (this) {
    initiate => 1.8,
    strategist => .45,
    commander => .25,
    nexus => .1,
  };
}

/// Deterministic NEXUS opponent. Every candidate is produced by the same
/// legal-action and ability engines used by the human player. Higher levels
/// add opponent-response search and bounded alpha-beta lookahead.
abstract final class NexusAi {
  static NexusAction chooseAction(
    NexusState state, {
    NexusAiDifficulty difficulty = NexusAiDifficulty.strategist,
    NexusAiPersona persona = NexusAiPersona.balanced,
  }) {
    final player = state.activePlayer;
    final actions = [...NexusEngine.legalActions(state)]
      ..sort((a, b) => _compareActions(a, b, player));
    if (actions.isEmpty) {
      throw const NexusRuleViolation('The AI has no legal action.');
    }

    NexusAction? best;
    var bestScore = double.negativeInfinity;
    var alpha = double.negativeInfinity;
    const beta = double.infinity;
    for (final action in actions) {
      final next = NexusEngine.apply(state, action);
      final score = _search(
        next,
        player,
        difficulty.searchDepth,
        alpha,
        beta,
        difficulty,
        persona,
      ) - _actionCost(action) * .22;
      if (score > bestScore) {
        bestScore = score;
        best = action;
      }
      if (score > alpha) alpha = score;
    }
    return best!;
  }

  static NexusAbilityAction? chooseAbilityAction(
    NexusState state, {
    NexusAiDifficulty difficulty = NexusAiDifficulty.strategist,
    NexusAiPersona persona = NexusAiPersona.balanced,
  }) {
    final player = state.activePlayer;
    final before = _evaluate(state, player, difficulty, persona);
    NexusAbilityAction? best;
    var bestGain = difficulty.abilityThreshold;
    final abilities = [...NexusAbilityEngine.legalActions(state)]
      ..sort((a, b) => _compareAbilities(a, b, player));
    for (final action in abilities) {
      final next = NexusAbilityEngine.apply(state, action);
      final score = _search(
        next,
        player,
        difficulty.searchDepth,
        double.negativeInfinity,
        double.infinity,
        difficulty,
        persona,
      );
      final gain = score - before - action.force.energyCost * .22;
      if (gain > bestGain) {
        bestGain = gain;
        best = action;
      }
    }
    return best;
  }

  static double _search(
    NexusState state,
    NexusPlayer perspective,
    int depth,
    double alpha,
    double beta,
    NexusAiDifficulty difficulty,
    NexusAiPersona persona,
  ) {
    if (depth <= 0 || state.finished) {
      return _evaluate(state, perspective, difficulty, persona);
    }

    final actions = NexusEngine.legalActions(state);
    if (actions.isEmpty) return _evaluate(state, perspective, difficulty, persona);

    final maximizing = state.activePlayer == perspective;
    final candidates = <({NexusState next, double order})>[];
    for (final action in actions) {
      final next = NexusEngine.apply(state, action);
      candidates.add((
        next: next,
        order: _evaluate(next, perspective, difficulty, persona),
      ));
    }
    // Commander and NEXUS search must account for the opponent's real force
    // powers as well as ordinary moves; these branches use the same ability
    // legality and transition code as a live match.
    for (final ability in NexusAbilityEngine.legalActions(state)) {
      final next = NexusAbilityEngine.apply(state, ability);
      candidates.add((
        next: next,
        order: _evaluate(next, perspective, difficulty, persona),
      ));
    }
    candidates.sort((a, b) => maximizing
        ? b.order.compareTo(a.order)
        : a.order.compareTo(b.order));
    final ordered = candidates.take(difficulty.beamWidth);

    var value = maximizing
        ? double.negativeInfinity
        : double.infinity;
    for (final candidate in ordered) {
      final score = _search(
        candidate.next,
        perspective,
        depth - 1,
        alpha,
        beta,
        difficulty,
        persona,
      );
      if (maximizing) {
        if (score > value) value = score;
        if (value > alpha) alpha = value;
      } else {
        if (score < value) value = score;
        if (value < beta) beta = value;
      }
      if (beta <= alpha) break;
    }
    return value;
  }

  static double _evaluate(
    NexusState state,
    NexusPlayer player,
    NexusAiDifficulty difficulty,
    NexusAiPersona persona,
  ) {
    final opponent = player.opponent;
    final relays = NexusObjectives.relayControl(state);
    final ownRelays = relays.forPlayer(player);
    final enemyRelays = relays.forPlayer(opponent);
    final initiate = difficulty == NexusAiDifficulty.initiate;
    var score = 0.0;

    for (final relay in NexusBoard.relays) {
      final isCenter = relay == const HexCoord(0, 0);
      final baseWeight = initiate
          ? (isCenter ? 9.0 : 5.0)
          : (isCenter ? 14.0 : 8.0);
      final weight = baseWeight * switch (persona) {
        NexusAiPersona.balanced => 1.0,
        NexusAiPersona.architect => isCenter ? .9 : 1.08,
        NexusAiPersona.conqueror => isCenter ? 1.12 : 1.08,
        NexusAiPersona.disruptor => isCenter ? 1.08 : 1.08,
        NexusAiPersona.warden => isCenter ? 1.12 : 1.05,
      };
      if (ownRelays.contains(relay)) score += weight;
      if (enemyRelays.contains(relay)) score -= weight;
    }

    final ownConnected = NexusEngine.connectedNodeIds(state, player);
    final enemyConnected = NexusEngine.connectedNodeIds(state, opponent);
    final ownNodes = state.nodes.values.where((n) => n.owner == player);
    final enemyNodes = state.nodes.values.where((n) => n.owner == opponent);

    for (final node in ownNodes) {
      final connectedWeight = initiate ? 1.2 : 2.4;
      score += ownConnected.contains(node.id)
          ? connectedWeight * switch (persona) {
              NexusAiPersona.balanced => 1.0,
              NexusAiPersona.architect => 1.65,
              NexusAiPersona.conqueror => 1.0,
              NexusAiPersona.disruptor => 1.05,
              NexusAiPersona.warden => 1.45,
            }
          : (initiate ? -.6 : -2.0);
      if (node.shielded) {
        score += (initiate ? .4 : .8) * switch (persona) {
          NexusAiPersona.balanced => 1.0,
          NexusAiPersona.architect => .9,
          NexusAiPersona.conqueror => .85,
          NexusAiPersona.disruptor => .75,
          NexusAiPersona.warden => 1.35,
        };
      }
    }
    for (final node in enemyNodes) {
      score -= (enemyConnected.contains(node.id) ? 1.5 : -.5) *
          (persona == NexusAiPersona.disruptor ? 1.35 : 1.0);
    }

    if (persona == NexusAiPersona.conqueror && ownConnected.isNotEmpty) {
      final ownPositions = state.nodes.values
          .where((node) => ownConnected.contains(node.id))
          .map((node) => node.position)
          .toList(growable: false);
      for (final relay in NexusBoard.relays.difference(ownRelays)) {
        final nearestDistance = ownPositions
            .map((position) => position.distanceTo(relay))
            .reduce((a, b) => a < b ? a : b);
        final approachValue = (4 - nearestDistance).clamp(0, 3);
        score += approachValue * (enemyRelays.contains(relay) ? .14 : .18);
      }
    }

    final formations = NexusObjectives.formations(state).forPlayer(player);
    score += formations.length * (initiate ? 1.0 : 2.2) *
        (persona == NexusAiPersona.architect ? 2.0 : 1.0);
    score += state.energyFor(player) * (initiate ? .3 : .55) *
        (persona == NexusAiPersona.warden ? 1.18 : 1.0);

    // Stronger levels explicitly price immediate tactical exposure.
    if (!initiate && state.activePlayer == opponent) {
      for (final action in NexusEngine.legalActions(state)) {
        if (action.kind == NexusActionKind.strike && action.target != null) {
          final target = state.nodes[action.target];
          if (target?.owner == player) score -= 3.2;
        }
      }
    }
    return score;
  }


  // Tie-breaking is expressed in the active player's coordinate frame.
  // This keeps equivalent positions equivalent after a 180-degree rotation
  // and player swap, instead of inheriting board-enumeration order.
  static HexCoord _relativeCoordinate(HexCoord cell, NexusPlayer player) =>
      player == NexusPlayer.alpha ? cell : HexCoord(-cell.q, -cell.r);

  static int _compareCoordinates(
    HexCoord? a,
    HexCoord? b,
    NexusPlayer player,
  ) {
    if (a == null) return b == null ? 0 : -1;
    if (b == null) return 1;
    final relativeA = _relativeCoordinate(a, player);
    final relativeB = _relativeCoordinate(b, player);
    final qOrder = relativeA.q.compareTo(relativeB.q);
    return qOrder != 0 ? qOrder : relativeA.r.compareTo(relativeB.r);
  }

  static int _compareActions(
    NexusAction a,
    NexusAction b,
    NexusPlayer player,
  ) {
    final kindOrder = a.kind.index.compareTo(b.kind.index);
    if (kindOrder != 0) return kindOrder;
    final sourceOrder = _compareCoordinates(a.source, b.source, player);
    return sourceOrder != 0
        ? sourceOrder
        : _compareCoordinates(a.target, b.target, player);
  }

  static int _compareAbilities(
    NexusAbilityAction a,
    NexusAbilityAction b,
    NexusPlayer player,
  ) {
    final forceOrder = a.force.index.compareTo(b.force.index);
    if (forceOrder != 0) return forceOrder;
    final sourceOrder = _compareCoordinates(a.source, b.source, player);
    return sourceOrder != 0
        ? sourceOrder
        : _compareCoordinates(a.target, b.target, player);
  }

  static double _actionCost(NexusAction action) => switch (action.kind) {
    NexusActionKind.strike => 2,
    NexusActionKind.deploy ||
    NexusActionKind.move ||
    NexusActionKind.fortify => 1,
    NexusActionKind.wait => 0,
  };
}
