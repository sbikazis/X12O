import 'package:flutter_test/flutter_test.dart';
import 'package:x12o/game/nexus/nexus_clock.dart';
import 'package:x12o/game/nexus/nexus_types.dart';

void main() {
  test('match formats use their specified rounds, banks and breaks', () {
    expect(NexusMatchFormat.quickRift.roundCount, 1);
    expect(NexusMatchFormat.quickRift.roundDurationSeconds, 300);
    expect(NexusMatchFormat.quickRift.playerBankSeconds, 180);
    expect(NexusMatchFormat.standardNexus.roundDurationSeconds, 180);
    expect(NexusMatchFormat.standardNexus.playerBankSeconds, 110);
    expect(NexusMatchFormat.standardNexus.breakSeconds, 30);
    expect(NexusMatchFormat.championsRift.breakSeconds, 45);
    expect(NexusMatchFormat.endlessConvergence.roundCount, 0);
  });

  test('personal thinking bank and action deadline tick independently', () {
    var clock = NexusClockState.start(NexusMatchFormat.standardNexus);
    clock = NexusMatchClock.tick(clock).state;
    expect(clock.bankFor(NexusPlayer.alpha), 109);
    expect(clock.roundSecondsRemaining, 179);
    expect(clock.actionSecondsRemaining, 24);
  });

  test('an action timeout auto-passes and records a violation', () {
    var clock = NexusClockState.start(NexusMatchFormat.quickRift);
    for (var i = 0; i < 25; i++) {
      final tick = NexusMatchClock.tick(clock);
      clock = tick.state;
      if (i == 24) expect(tick.autoPass, isTrue);
    }
    expect(clock.violationsFor(NexusPlayer.alpha), 1);
    expect(clock.actionSecondsRemaining, 25);
  });

  test('three action-time violations cause a forfeit', () {
    var clock = NexusClockState.start(NexusMatchFormat.quickRift);
    for (var violation = 0; violation < 3; violation++) {
      for (var second = 0; second < 25; second++) {
        clock = NexusMatchClock.tick(clock).state;
      }
    }
    expect(clock.phase, NexusClockPhase.finished);
    expect(clock.winner, NexusPlayer.beta);
    expect(clock.violationsFor(NexusPlayer.alpha), 3);
  });

  test('empty personal bank causes immediate forfeit', () {
    var clock = NexusClockState.start(NexusMatchFormat.endlessConvergence);
    for (var second = 0; second < 300; second++) {
      if (clock.actionSecondsRemaining == 1) {
        clock = NexusMatchClock.acceptedAction(clock);
      }
      clock = NexusMatchClock.tick(clock).state;
    }
    expect(clock.phase, NexusClockPhase.finished);
    expect(clock.winner, NexusPlayer.beta);
  });

  test('round buzzer freezes state for judging and starts the break', () {
    var clock = NexusClockState.start(NexusMatchFormat.standardNexus);
    for (var second = 0; second < 180; second++) {
      clock = NexusMatchClock.acceptedAction(clock);
      clock = NexusMatchClock.tick(clock).state;
      if ((second + 1) % 2 == 0) {
        clock = NexusMatchClock.switchTurn(
          clock,
          clock.activePlayer.opponent,
        );
      }
    }
    expect(clock.phase, NexusClockPhase.roundEnded);
    clock = NexusMatchClock.finishRound(clock);
    expect(clock.phase, NexusClockPhase.breakTime);
    for (var second = 0; second < 30; second++) {
      clock = NexusMatchClock.tick(clock).state;
    }
    expect(clock.phase, NexusClockPhase.ready);
    clock = NexusMatchClock.startNextRound(clock);
    expect(clock.roundNumber, 2);
    expect(clock.activePlayer, NexusPlayer.beta);
    expect(clock.bankFor(NexusPlayer.alpha), 110);
    expect(clock.bankFor(NexusPlayer.beta), 110);
  });

  test('round opener alternates even when buzzer lands mid-turn', () {
    var clock = NexusClockState.start(NexusMatchFormat.standardNexus);
    clock = NexusMatchClock.switchTurn(clock, NexusPlayer.beta);
    clock = clock.copyWith(phase: NexusClockPhase.roundEnded);
    clock = NexusMatchClock.finishRound(clock);
    for (var second = 0; second < 30; second++) {
      clock = NexusMatchClock.tick(clock).state;
    }
    clock = NexusMatchClock.startNextRound(clock);
    expect(clock.activePlayer, NexusPlayer.beta);
    expect(clock.firstPlayer, NexusPlayer.alpha);
  });

  test('round opener alternates across all rounds and preserves first player', () {
    var clock = NexusClockState.start(
      NexusMatchFormat.standardNexus,
      firstPlayer: NexusPlayer.beta,
    );

    final expectedOpeners = [
      NexusPlayer.beta,
      NexusPlayer.alpha,
      NexusPlayer.beta,
    ];
    for (var round = 0; round < expectedOpeners.length; round++) {
      expect(clock.activePlayer, expectedOpeners[round]);
      expect(clock.firstPlayer, NexusPlayer.beta);

      clock = clock.copyWith(phase: NexusClockPhase.roundEnded);
      clock = NexusMatchClock.finishRound(clock);
      if (round == expectedOpeners.length - 1) break;

      for (var second = 0; second < 30; second++) {
        clock = NexusMatchClock.tick(clock).state;
      }
      clock = NexusMatchClock.startNextRound(clock);
    }

    expect(clock.phase, NexusClockPhase.finished);
  });

  test('Quick Rift finishes after one judged round', () {
    var clock = NexusClockState.start(NexusMatchFormat.quickRift);
    for (var second = 0; second < 300; second++) {
      clock = NexusMatchClock.acceptedAction(clock);
      clock = NexusMatchClock.tick(clock).state;
      if ((second + 1) % 2 == 0) {
        clock = NexusMatchClock.switchTurn(
          clock,
          clock.activePlayer.opponent,
        );
      }
    }
    clock = NexusMatchClock.finishRound(clock, matchWinner: NexusPlayer.alpha);
    expect(clock.phase, NexusClockPhase.finished);
    expect(clock.winner, NexusPlayer.alpha);
  });
}
