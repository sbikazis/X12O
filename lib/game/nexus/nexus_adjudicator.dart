import 'nexus_abilities.dart';
import 'nexus_engine.dart';
import 'nexus_objectives.dart';
import 'nexus_state.dart';
import 'nexus_types.dart';

enum NexusVictoryReason { nexusDominance, coreCollapse, surrender, timeForfeit, judgesDecision }

class NexusVictory {
  const NexusVictory({required this.winner, required this.reason});
  final NexusPlayer winner;
  final NexusVictoryReason reason;
}

/// Stateful match-level adjudicator. Call [observeAfterAction] after every
/// accepted action and [checkTurnStart] immediately after each turn transition.
class NexusMatchAdjudicator {
  NexusPlayer? _dominanceClaimant;
  int? _claimTurnNumber;
  NexusVictory? _result;

  NexusPlayer? get dominanceClaimant => _dominanceClaimant;
  NexusVictory? get result => _result;

  NexusVictory? observeAfterAction(NexusState state) {
    if (_result != null) return _result;
    final claimant = _dominanceClaimant;
    if (claimant != null) {
      // Any loss of the five-Relay condition during the response window
      // cancels the claim; control must be maintained continuously.
      if (!NexusObjectives.hasNexusDominance(state, claimant)) {
        _dominanceClaimant = null;
        _claimTurnNumber = null;
        return null;
      }
      if (state.activePlayer == claimant &&
          state.turnNumber >= (_claimTurnNumber ?? state.turnNumber) + 2) {
        _result = NexusVictory(
          winner: claimant,
          reason: NexusVictoryReason.nexusDominance,
        );
        return _result;
      }
      return null;
    }

    final active = state.activePlayer;
    if (NexusObjectives.hasNexusDominance(state, active)) {
      _dominanceClaimant = active;
      _claimTurnNumber = state.turnNumber;
    }
    return null;
  }

  NexusVictory? checkTurnStart(NexusState state) {
    if (_result != null) return _result;
    final player = state.activePlayer;
    if (NexusEngine.connectedNodeIds(state, player).isNotEmpty) return null;

    final canDeploy = NexusEngine.legalActions(state)
        .any((action) => action.kind == NexusActionKind.deploy);
    final legalAbilities = NexusAbilityEngine.legalActions(state);
    final canReconnectWithTide = legalAbilities
        .any((action) => action.force == NexusForce.tide);
    final anchorNeighbors = NexusBoard.anchors[player]!.neighbors.toSet();
    final canRestoreWithLife = legalAbilities.any((action) =>
        action.force == NexusForce.life &&
        anchorNeighbors.contains(action.target));
    if (!canDeploy && !canReconnectWithTide && !canRestoreWithLife) {
      _result = NexusVictory(
        winner: player.opponent,
        reason: NexusVictoryReason.coreCollapse,
      );
    }
    return _result;
  }

  NexusVictory declareSurrender(NexusPlayer surrenderingPlayer) {
    return _result ??= NexusVictory(
      winner: surrenderingPlayer.opponent,
      reason: NexusVictoryReason.surrender,
    );
  }

  NexusVictory declareTimeForfeit(NexusPlayer expiredPlayer) {
    return _result ??= NexusVictory(
      winner: expiredPlayer.opponent,
      reason: NexusVictoryReason.timeForfeit,
    );
  }
}
