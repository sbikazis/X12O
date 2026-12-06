import 'nexus_engine.dart';
import 'nexus_state.dart';
import 'nexus_types.dart';

/// A board snapshot of the Relays currently held by each player.
class NexusRelaySnapshot {
  NexusRelaySnapshot({
    required Set<HexCoord> alpha,
    required Set<HexCoord> beta,
  })  : alpha = Set.unmodifiable(alpha),
        beta = Set.unmodifiable(beta);

  final Set<HexCoord> alpha;
  final Set<HexCoord> beta;

  Set<HexCoord> forPlayer(NexusPlayer player) =>
      player == NexusPlayer.alpha ? alpha : beta;
}

enum NexusFormation { triad, bridge, crown }

class NexusFormationSnapshot {
  NexusFormationSnapshot({
    required Map<NexusPlayer, Set<NexusFormation>> formations,
  }) : formations = Map.unmodifiable({
          for (final entry in formations.entries)
            entry.key: Set<NexusFormation>.unmodifiable(entry.value),
        });

  final Map<NexusPlayer, Set<NexusFormation>> formations;

  Set<NexusFormation> forPlayer(NexusPlayer player) =>
      formations[player] ?? const {};
}

/// Pure objective queries. Time accumulation and round boundaries are owned by
/// the authoritative match/session layer, not inferred from a local frame.
abstract final class NexusObjectives {
  static NexusRelaySnapshot relayControl(NexusState state) {
    final connected = {
      for (final player in NexusPlayer.values)
        player: NexusEngine.connectedNodeIds(state, player),
    };
    final controlled = {
      for (final player in NexusPlayer.values) player: <HexCoord>{},
    };

    for (final relay in NexusBoard.relays) {
      final node = state.nodes[relay];
      if (node != null && !state.suppressedRelays.contains(relay) &&
          connected[node.owner]!.contains(node.id)) {
        controlled[node.owner]!.add(relay);
      }
    }

    return NexusRelaySnapshot(
      alpha: controlled[NexusPlayer.alpha]!,
      beta: controlled[NexusPlayer.beta]!,
    );
  }

  static NexusFormationSnapshot formations(NexusState state) {
    final result = <NexusPlayer, Set<NexusFormation>>{
      for (final player in NexusPlayer.values) player: <NexusFormation>{},
    };

    for (final player in NexusPlayer.values) {
      final connectedIds = NexusEngine.connectedNodeIds(state, player);
      final nodes = state.nodes.values
          .where((node) => node.owner == player && connectedIds.contains(node.id))
          .toList(growable: false);

      if (_hasTriad(nodes)) result[player]!.add(NexusFormation.triad);
      if (_hasBridge(nodes)) result[player]!.add(NexusFormation.bridge);
      if (_hasCrown(nodes)) result[player]!.add(NexusFormation.crown);
    }

    return NexusFormationSnapshot(formations: result);
  }

  /// The board condition for a NEXUS DOMINANCE attempt.
  /// Match state must separately verify that it survives the opponent's
  /// complete response turn before awarding the win.
  static bool hasNexusDominance(NexusState state, NexusPlayer player) {
    final controlled = relayControl(state).forPlayer(player);
    return controlled.contains(const HexCoord(0, 0)) &&
        controlled.where((cell) => cell != const HexCoord(0, 0)).length >= 4;
  }

  static Set<HexCoord> crownRelays(NexusState state, NexusPlayer player) =>
      NexusEngine.crownRelays(state, player);

  static bool _hasTriad(List<NexusNode> nodes) {
    for (var i = 0; i < nodes.length; i++) {
      for (var j = i + 1; j < nodes.length; j++) {
        if (!NexusBoard.areAdjacent(nodes[i].position, nodes[j].position)) {
          continue;
        }
        for (var k = j + 1; k < nodes.length; k++) {
          if (NexusBoard.areAdjacent(nodes[i].position, nodes[k].position) &&
              NexusBoard.areAdjacent(nodes[j].position, nodes[k].position)) {
            return true;
          }
        }
      }
    }
    return false;
  }

  static bool _hasBridge(List<NexusNode> nodes) {
    final byPosition = {for (final node in nodes) node.position: node};
    final relayNodes = nodes
        .where((node) => NexusBoard.isRelay(node.position))
        .toList(growable: false);

    for (var i = 0; i < relayNodes.length; i++) {
      for (var j = i + 1; j < relayNodes.length; j++) {
        final start = relayNodes[i].position;
        final goal = relayNodes[j].position;
        final queue = <(HexCoord, int)>[(start, 1)];
        final visited = <HexCoord>{start};

        for (var cursor = 0; cursor < queue.length; cursor++) {
          final (position, length) = queue[cursor];
          if (position == goal && length >= 4) return true;
          for (final neighbor in position.neighbors) {
            if (byPosition.containsKey(neighbor) && visited.add(neighbor)) {
              queue.add((neighbor, length + 1));
            }
          }
        }
      }
    }
    return false;
  }

  static bool _hasCrown(List<NexusNode> nodes) {
    final byPosition = {for (final node in nodes) node.position: node};
    const directionPairs = [
      [0, 2, 4],
      [1, 3, 5],
    ];

    for (final relay in NexusBoard.relays) {
      final neighbors = relay.neighbors.toList(growable: false);
      for (final directions in directionPairs) {
        if (directions.every((index) => byPosition.containsKey(neighbors[index]))) {
          return true;
        }
      }
    }
    return false;
  }
}

class NexusRoundPerformance {
  const NexusRoundPerformance({
    required this.outerRelayControlSeconds,
    required this.connectedNodeSeconds,
    required this.centralRelayControlSeconds,
    required this.tacticalImpactUnits,
    required this.formationPoints,
    this.totalOwnedNodeSeconds = 0,
  });

  final double outerRelayControlSeconds;
  final double connectedNodeSeconds;
  final double centralRelayControlSeconds;
  final double tacticalImpactUnits;
  final double formationPoints;
  final double totalOwnedNodeSeconds;

  double rawFor(NexusJudgeCategory category) => switch (category) {
        NexusJudgeCategory.relayControl => outerRelayControlSeconds,
        NexusJudgeCategory.networkIntegrity =>
          totalOwnedNodeSeconds > 0
              ? connectedNodeSeconds / totalOwnedNodeSeconds
              : connectedNodeSeconds,
        NexusJudgeCategory.strategicDominance => centralRelayControlSeconds,
        NexusJudgeCategory.tacticalImpact => tacticalImpactUnits,
        NexusJudgeCategory.constellationMastery => formationPoints,
      };
}

enum NexusJudgeCategory {
  relayControl,
  networkIntegrity,
  strategicDominance,
  tacticalImpact,
  constellationMastery,
}

class NexusJudgeScorecard {
  const NexusJudgeScorecard({
    required this.alphaTotal,
    required this.betaTotal,
    required this.alphaByCategory,
    required this.betaByCategory,
  });

  static const Map<NexusJudgeCategory, double> weights = {
    NexusJudgeCategory.relayControl: 40,
    NexusJudgeCategory.networkIntegrity: 20,
    NexusJudgeCategory.strategicDominance: 15,
    NexusJudgeCategory.tacticalImpact: 15,
    NexusJudgeCategory.constellationMastery: 10,
  };

  final double alphaTotal;
  final double betaTotal;
  final Map<NexusJudgeCategory, double> alphaByCategory;
  final Map<NexusJudgeCategory, double> betaByCategory;

  static NexusJudgeScorecard score({
    required NexusRoundPerformance alpha,
    required NexusRoundPerformance beta,
  }) {
    final alphaScores = <NexusJudgeCategory, double>{};
    final betaScores = <NexusJudgeCategory, double>{};

    for (final category in NexusJudgeCategory.values) {
      final weight = weights[category]!;
      final a = alpha.rawFor(category).clamp(0, double.infinity);
      final b = beta.rawFor(category).clamp(0, double.infinity);
      final total = a + b;

      if (total == 0) {
        alphaScores[category] = weight / 2;
        betaScores[category] = weight / 2;
      } else {
        alphaScores[category] = weight * a / total;
        betaScores[category] = weight * b / total;
      }
    }

    return NexusJudgeScorecard(
      alphaTotal: alphaScores.values.fold(0, (sum, value) => sum + value),
      betaTotal: betaScores.values.fold(0, (sum, value) => sum + value),
      alphaByCategory: Map.unmodifiable(alphaScores),
      betaByCategory: Map.unmodifiable(betaScores),
    );
  }

  static const double tieEpsilon = 0.000001;

  NexusPlayer? get winner {
    if (alphaTotal - betaTotal > tieEpsilon) return NexusPlayer.alpha;
    if (betaTotal - alphaTotal > tieEpsilon) return NexusPlayer.beta;
    return null;
  }
}


/// Deterministic multi-round match tie-breaker shared with the Worker.
///
/// Network integrity is aggregated from total connected-node-seconds divided
/// by total owned-node-seconds; averaging per-round ratios would overweight
/// short rounds and rounds with very few owned nodes.
abstract final class NexusMatchTiebreaker {
  static const double tieEpsilon = 0.000001;

  static NexusPlayer? compare({
    required double alphaPoints,
    required double betaPoints,
    required List<NexusRoundPerformance> alphaRounds,
    required List<NexusRoundPerformance> betaRounds,
  }) {
    int compareRaw(double a, double b) {
      final safeA = a.isFinite ? a.clamp(0, double.infinity).toDouble() : 0.0;
      final safeB = b.isFinite ? b.clamp(0, double.infinity).toDouble() : 0.0;
      if (safeA - safeB > tieEpsilon) return 1;
      if (safeB - safeA > tieEpsilon) return -1;
      return 0;
    }

    final points = compareRaw(alphaPoints, betaPoints);
    if (points != 0) return points > 0 ? NexusPlayer.alpha : NexusPlayer.beta;

    double sum(List<NexusRoundPerformance> rounds,
            double Function(NexusRoundPerformance) read) =>
        rounds.fold<double>(0, (total, round) {
          final value = read(round);
          return total + (value.isFinite ? value.clamp(0, double.infinity).toDouble() : 0.0);
        });

    final alphaOuter = sum(alphaRounds, (round) => round.outerRelayControlSeconds);
    final betaOuter = sum(betaRounds, (round) => round.outerRelayControlSeconds);
    var comparison = compareRaw(alphaOuter, betaOuter);
    if (comparison != 0) return comparison > 0 ? NexusPlayer.alpha : NexusPlayer.beta;

    final alphaCenter = sum(alphaRounds, (round) => round.centralRelayControlSeconds);
    final betaCenter = sum(betaRounds, (round) => round.centralRelayControlSeconds);
    comparison = compareRaw(alphaCenter, betaCenter);
    if (comparison != 0) return comparison > 0 ? NexusPlayer.alpha : NexusPlayer.beta;

    final alphaOwned = sum(alphaRounds, (round) => round.totalOwnedNodeSeconds);
    final betaOwned = sum(betaRounds, (round) => round.totalOwnedNodeSeconds);
    final alphaConnected = sum(alphaRounds, (round) => round.connectedNodeSeconds);
    final betaConnected = sum(betaRounds, (round) => round.connectedNodeSeconds);
    final alphaIntegrity = alphaOwned > 0 ? alphaConnected / alphaOwned : alphaConnected;
    final betaIntegrity = betaOwned > 0 ? betaConnected / betaOwned : betaConnected;
    comparison = compareRaw(alphaIntegrity, betaIntegrity);
    if (comparison != 0) return comparison > 0 ? NexusPlayer.alpha : NexusPlayer.beta;

    final alphaTactical = sum(alphaRounds, (round) => round.tacticalImpactUnits);
    final betaTactical = sum(betaRounds, (round) => round.tacticalImpactUnits);
    comparison = compareRaw(alphaTactical, betaTactical);
    if (comparison != 0) return comparison > 0 ? NexusPlayer.alpha : NexusPlayer.beta;

    return null;
  }
}

/// Accumulates deterministic, time-integrated round evidence. Call [sample]
/// from the authoritative one-second match clock, never from a render frame.
class NexusRoundAccumulator {
  final Map<NexusPlayer, double> _outerRelaySeconds = {
    for (final p in NexusPlayer.values) p: 0,
  };
  final Map<NexusPlayer, double> _connectedNodeSeconds = {
    for (final p in NexusPlayer.values) p: 0,
  };
  final Map<NexusPlayer, double> _ownedNodeSeconds = {
    for (final p in NexusPlayer.values) p: 0,
  };
  final Map<NexusPlayer, double> _centralRelaySeconds = {
    for (final p in NexusPlayer.values) p: 0,
  };
  NexusPlayer? _centerClaimant;
  int? _centerOpponentTurnsAtClaim;
  final Map<NexusPlayer, double> _tacticalImpact = {
    for (final p in NexusPlayer.values) p: 0,
  };
  final Map<NexusPlayer, Set<NexusFormation>> _formations = {
    for (final p in NexusPlayer.values) p: <NexusFormation>{},
  };

  static const double tacticalImpactCap = 10;

  void sample(NexusState state, {double seconds = 1}) {
    if (seconds <= 0) return;
    final control = NexusObjectives.relayControl(state);
    const center = HexCoord(0, 0);
    for (final player in NexusPlayer.values) {
      final held = control.forPlayer(player);
      _outerRelaySeconds[player] =
          _outerRelaySeconds[player]! +
          held.where((relay) => relay != center).length * seconds;
      final connected = NexusEngine.connectedNodeIds(state, player);
      final ownedCount =
          state.nodes.values.where((node) => node.owner == player).length;
      _ownedNodeSeconds[player] =
          _ownedNodeSeconds[player]! + ownedCount * seconds;
      _connectedNodeSeconds[player] =
          _connectedNodeSeconds[player]! + connected.length * seconds;
    }

    // Central control only scores after the opponent has completed one full
    // response turn while the same connected player keeps the center.
    NexusPlayer? centerOwner;
    for (final player in NexusPlayer.values) {
      if (control.forPlayer(player).contains(center)) {
        centerOwner = player;
        break;
      }
    }
    if (centerOwner == null) {
      _centerClaimant = null;
      _centerOpponentTurnsAtClaim = null;
    } else if (_centerClaimant != centerOwner) {
      _centerClaimant = centerOwner;
      _centerOpponentTurnsAtClaim =
          state.completedTurnsFor(centerOwner.opponent);
    } else if (state.completedTurnsFor(centerOwner.opponent) >
        (_centerOpponentTurnsAtClaim ??
            state.completedTurnsFor(centerOwner.opponent))) {
      _centralRelaySeconds[centerOwner] =
          _centralRelaySeconds[centerOwner]! + seconds;
    }

    final formations = NexusObjectives.formations(state);
    for (final player in NexusPlayer.values) {
      _formations[player]!.addAll(formations.forPlayer(player));
    }
  }

  /// Adds a bounded tactical event value; raw values cannot grow without limit.
  void recordTacticalImpact(NexusPlayer player, double units) {
    if (units <= 0) return;
    _tacticalImpact[player] =
        (_tacticalImpact[player]! + units).clamp(0, tacticalImpactCap).toDouble();
  }

  /// Each formation type contributes at most once per player per round.
  void recordFormation(NexusPlayer player, NexusFormation formation) {
    _formations[player]!.add(formation);
  }

  NexusRoundPerformance performanceFor(NexusPlayer player) =>
      NexusRoundPerformance(
        outerRelayControlSeconds: _outerRelaySeconds[player]!,
        connectedNodeSeconds: _connectedNodeSeconds[player]!,
        totalOwnedNodeSeconds: _ownedNodeSeconds[player]!,
        centralRelayControlSeconds: _centralRelaySeconds[player]!,
        tacticalImpactUnits: _tacticalImpact[player]!,
        formationPoints: _formations[player]!.length.toDouble(),
      );
}
