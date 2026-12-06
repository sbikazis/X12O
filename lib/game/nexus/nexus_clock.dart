import 'nexus_types.dart';

enum NexusMatchFormat { quickRift, standardNexus, championsRift, endlessConvergence }
enum NexusClockPhase { playing, roundEnded, breakTime, ready, finished }

extension NexusMatchFormatInfo on NexusMatchFormat {
  int get roundCount => switch (this) {
    NexusMatchFormat.quickRift => 1,
    NexusMatchFormat.standardNexus || NexusMatchFormat.championsRift => 3,
    NexusMatchFormat.endlessConvergence => 0,
  };
  int get roundDurationSeconds => switch (this) {
    NexusMatchFormat.quickRift || NexusMatchFormat.championsRift => 300,
    NexusMatchFormat.standardNexus => 180,
    NexusMatchFormat.endlessConvergence => 0,
  };
  int get playerBankSeconds => switch (this) {
    NexusMatchFormat.quickRift || NexusMatchFormat.championsRift => 180,
    NexusMatchFormat.standardNexus => 110,
    NexusMatchFormat.endlessConvergence => 300,
  };
  int get breakSeconds => switch (this) {
    NexusMatchFormat.standardNexus => 30,
    NexusMatchFormat.championsRift => 45,
    NexusMatchFormat.quickRift || NexusMatchFormat.endlessConvergence => 0,
  };
}

class NexusClockState {
  NexusClockState({
    required this.format,
    required this.activePlayer,
    NexusPlayer? firstPlayer,
    required Map<NexusPlayer, int> playerBanks,
    required Map<NexusPlayer, int> timeViolations,
    this.roundNumber = 1,
    this.roundSecondsRemaining = 0,
    this.actionSecondsRemaining = 25,
    this.breakSecondsRemaining = 0,
    this.phase = NexusClockPhase.playing,
    this.winner,
  })  : firstPlayer = firstPlayer ?? activePlayer,
        playerBanks = Map.unmodifiable(playerBanks),
        timeViolations = Map.unmodifiable(timeViolations);

  factory NexusClockState.start(
    NexusMatchFormat format, {
    NexusPlayer firstPlayer = NexusPlayer.alpha,
  }) => NexusClockState(
    format: format,
    activePlayer: firstPlayer,
    firstPlayer: firstPlayer ?? this.firstPlayer,
    playerBanks: {
      for (final p in NexusPlayer.values) p: format.playerBankSeconds,
    },
    timeViolations: const {NexusPlayer.alpha: 0, NexusPlayer.beta: 0},
    roundSecondsRemaining: format.roundDurationSeconds,
  );

  final NexusMatchFormat format;
  final NexusPlayer activePlayer;
  final NexusPlayer firstPlayer;
  final Map<NexusPlayer, int> playerBanks;
  final Map<NexusPlayer, int> timeViolations;
  final int roundNumber;
  final int roundSecondsRemaining;
  final int actionSecondsRemaining;
  final int breakSecondsRemaining;
  final NexusClockPhase phase;
  final NexusPlayer? winner;

  int bankFor(NexusPlayer player) => playerBanks[player] ?? 0;
  int violationsFor(NexusPlayer player) => timeViolations[player] ?? 0;

  NexusClockState copyWith({
    NexusPlayer? activePlayer,
    NexusPlayer? firstPlayer,
    Map<NexusPlayer, int>? playerBanks,
    Map<NexusPlayer, int>? timeViolations,
    int? roundNumber,
    int? roundSecondsRemaining,
    int? actionSecondsRemaining,
    int? breakSecondsRemaining,
    NexusClockPhase? phase,
    NexusPlayer? winner,
  }) => NexusClockState(
    format: format,
    activePlayer: activePlayer ?? this.activePlayer,
    firstPlayer: firstPlayer,
    playerBanks: playerBanks ?? this.playerBanks,
    timeViolations: timeViolations ?? this.timeViolations,
    roundNumber: roundNumber ?? this.roundNumber,
    roundSecondsRemaining: roundSecondsRemaining ?? this.roundSecondsRemaining,
    actionSecondsRemaining: actionSecondsRemaining ?? this.actionSecondsRemaining,
    breakSecondsRemaining: breakSecondsRemaining ?? this.breakSecondsRemaining,
    phase: phase ?? this.phase,
    winner: winner ?? this.winner,
  );
}

class NexusClockTick {
  const NexusClockTick(this.state, {this.autoPass = false, this.roundExpired = false});
  final NexusClockState state;
  final bool autoPass;
  final bool roundExpired;
}

abstract final class NexusMatchClock {
  static const actionDeadlineSeconds = 25;
  static const maxActionTimeViolations = 3;

  static NexusClockTick tick(NexusClockState state) {
    if (state.phase == NexusClockPhase.finished ||
        state.phase == NexusClockPhase.roundEnded ||
        state.phase == NexusClockPhase.ready) {
      return NexusClockTick(state);
    }
    if (state.phase == NexusClockPhase.breakTime) {
      final remaining = (state.breakSecondsRemaining - 1).clamp(0, 1000000);
      return NexusClockTick(state.copyWith(
        breakSecondsRemaining: remaining,
        phase: remaining == 0 ? NexusClockPhase.ready : NexusClockPhase.breakTime,
      ));
    }

    final player = state.activePlayer;
    final banks = Map<NexusPlayer, int>.of(state.playerBanks)
      ..[player] = (state.bankFor(player) - 1).clamp(0, 1000000);
    final roundRemaining = state.format == NexusMatchFormat.endlessConvergence
        ? 0
        : (state.roundSecondsRemaining - 1).clamp(0, 1000000);
    final actionRemaining = (state.actionSecondsRemaining - 1).clamp(0, actionDeadlineSeconds);
    final base = state.copyWith(
      playerBanks: banks,
      roundSecondsRemaining: roundRemaining,
      actionSecondsRemaining: actionRemaining,
    );

    // The global round buzzer takes precedence at the exact boundary:
    // no new action or personal-bank forfeit is accepted at/after the buzzer.
    if (state.format != NexusMatchFormat.endlessConvergence &&
        roundRemaining == 0) {
      return NexusClockTick(base.copyWith(phase: NexusClockPhase.roundEnded),
        roundExpired: true);
    }

    if (banks[player] == 0) {
      return NexusClockTick(base.copyWith(
        phase: NexusClockPhase.finished,
        winner: player.opponent,
      ));
    }

    if (actionRemaining == 0) {
      final violations = Map<NexusPlayer, int>.of(state.timeViolations)
        ..[player] = state.violationsFor(player) + 1;
      final count = violations[player]!;
      if (count >= maxActionTimeViolations) {
        return NexusClockTick(base.copyWith(
          timeViolations: violations,
          phase: NexusClockPhase.finished,
          winner: player.opponent,
        ));
      }
      return NexusClockTick(base.copyWith(
        timeViolations: violations,
        actionSecondsRemaining: actionDeadlineSeconds,
      ), autoPass: true);
    }

    return NexusClockTick(base);
  }

  static NexusClockState acceptedAction(NexusClockState state) =>
      state.copyWith(actionSecondsRemaining: actionDeadlineSeconds);

  static NexusClockState switchTurn(
    NexusClockState state,
    NexusPlayer nextPlayer,
  ) => state.copyWith(
    activePlayer: nextPlayer,
    actionSecondsRemaining: actionDeadlineSeconds,
  );

  /// Called after the round judge has recorded its scorecard.
  static NexusClockState finishRound(
    NexusClockState state, {
    NexusPlayer? matchWinner,
  }) {
    if (state.phase != NexusClockPhase.roundEnded) return state;
    if (state.roundNumber >= state.format.roundCount &&
        state.format != NexusMatchFormat.endlessConvergence) {
      return state.copyWith(phase: NexusClockPhase.finished, winner: matchWinner);
    }
    if (state.format == NexusMatchFormat.endlessConvergence) {
      return state.copyWith(phase: NexusClockPhase.finished, winner: matchWinner);
    }
    return state.copyWith(
      phase: state.format.breakSeconds > 0
          ? NexusClockPhase.breakTime
          : NexusClockPhase.ready,
      breakSecondsRemaining: state.format.breakSeconds,
    );
  }

  static NexusClockState startNextRound(NexusClockState state) {
    if (state.phase != NexusClockPhase.ready) return state;
    final nextPlayer = state.roundNumber.isOdd
        ? state.firstPlayer.opponent
        : state.firstPlayer;
    return state.copyWith(
      activePlayer: nextPlayer,
      roundNumber: state.roundNumber + 1,
      playerBanks: {
        for (final p in NexusPlayer.values) p: state.format.playerBankSeconds,
      },
      roundSecondsRemaining: state.format.roundDurationSeconds,
      actionSecondsRemaining: actionDeadlineSeconds,
      phase: NexusClockPhase.playing,
    );
  }
}
