import 'nexus_engine.dart';
import 'nexus_abilities.dart';
import 'nexus_objectives.dart';
import 'nexus_state.dart';
import 'nexus_types.dart';

/// Deterministic one-ply tactical opponent for the first local Nexus release.
/// It evaluates every legal action using the same rules and objective queries
/// as the human player; it never invents or bypasses a legal move.
abstract final class NexusAi {
  static NexusAction chooseAction(NexusState state) {
    final player = state.activePlayer;
    final actions = NexusEngine.legalActions(state);
    if (actions.isEmpty) {
      throw const NexusRuleViolation('The AI has no legal action.');
    }

    NexusAction? best;
    var bestScore = double.negativeInfinity;
    for (final action in actions) {
      final next = NexusEngine.apply(state, action);
      final score = _evaluate(next, player) - _actionCost(action) * .22;
      if (score > bestScore) {
        bestScore = score;
        best = action;
      }
    }
    return best!;
  }

  static NexusAbilityAction? chooseAbilityAction(NexusState state) {
    final player = state.activePlayer;
    final before = _evaluate(state, player);
    NexusAbilityAction? best;
    var bestGain = .45;
    for (final action in NexusAbilityEngine.legalActions(state)) {
      final next = NexusAbilityEngine.apply(state, action);
      final gain = _evaluate(next, player) - before -
          action.force.energyCost * .22;
      if (gain > bestGain) {
        bestGain = gain;
        best = action;
      }
    }
    return best;
  }

  static double _evaluate(NexusState state, NexusPlayer player) {
    final opponent = player.opponent;
    final relays = NexusObjectives.relayControl(state);
    final ownRelays = relays.forPlayer(player);
    final enemyRelays = relays.forPlayer(opponent);
    var score = 0.0;

    for (final relay in NexusBoard.relays) {
      final weight = relay == const HexCoord(0, 0) ? 14.0 : 8.0;
      if (ownRelays.contains(relay)) score += weight;
      if (enemyRelays.contains(relay)) score -= weight;
    }

    final ownConnected = NexusEngine.connectedNodeIds(state, player);
    final enemyConnected = NexusEngine.connectedNodeIds(state, opponent);
    final ownNodes = state.nodes.values.where((n) => n.owner == player);
    final enemyNodes = state.nodes.values.where((n) => n.owner == opponent);

    for (final node in ownNodes) {
      score += ownConnected.contains(node.id) ? 2.4 : -2.0;
      if (node.shielded) score += .8;
    }
    for (final node in enemyNodes) {
      score -= enemyConnected.contains(node.id) ? 1.5 : -.5;
    }

    final formations = NexusObjectives.formations(state).forPlayer(player);
    score += formations.length * 2.2;
    score += state.energyFor(player) * .55;

    // Prefer a position that is not immediately exposed to a legal enemy hit.
    if (state.activePlayer == opponent) {
      for (final action in NexusEngine.legalActions(state)) {
        if (action.kind == NexusActionKind.strike && action.target != null) {
          final target = state.nodes[action.target];
          if (target?.owner == player) score -= 3.2;
        }
      }
    }
    return score;
  }

  static double _actionCost(NexusAction action) => switch (action.kind) {
        NexusActionKind.strike => 2,
        NexusActionKind.deploy ||
        NexusActionKind.move ||
        NexusActionKind.fortify => 1,
        NexusActionKind.wait => 0,
      };
}
