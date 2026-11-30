import 'game_engine.dart';
import 'game_state.dart';

enum TrainingTier { beginner, advanced, master }

extension TrainingTierInfo on TrainingTier {
  String get title => switch (this) {
        TrainingTier.beginner => 'BEGINNER',
        TrainingTier.advanced => 'ADVANCED',
        TrainingTier.master => 'MASTER',
      };
  String get subtitle => switch (this) {
        TrainingTier.beginner => 'Build reliable pattern-reading instincts',
        TrainingTier.advanced => 'Calculate combos, momentum and defensive replies',
        TrainingTier.master => 'Find the strongest move under layered pressure',
      };
}

class TrainingPuzzle {
  const TrainingPuzzle({
    required this.id,
    required this.title,
    required this.goal,
    required this.xCells,
    required this.oCells,
    required this.turn,
    required this.bestMove,
    required this.hint,
    required this.explanation,
    this.tier = TrainingTier.beginner,
    this.goodMoves = const [],
    this.moves = 0,
    this.xMomentum = 0,
    this.oMomentum = 0,
    this.hotZoneClaimedZone = -1,
    this.hotZoneClaimedEpoch = -1,
  });

  final String id, title, goal, hint, explanation;
  final List<int> xCells, oCells, goodMoves;
  final Mark turn;
  final int bestMove, moves, xMomentum, oMomentum;
  final int hotZoneClaimedZone, hotZoneClaimedEpoch;
  final TrainingTier tier;

  GameState get initialState {
    final board = List<Mark?>.filled(GameEngine.cells, null);
    for (final cell in xCells) {
      board[cell] = Mark.x;
    }
    for (final cell in oCells) {
      board[cell] = Mark.o;
    }
    return GameState(
      board: board,
      turn: turn,
      moves: moves,
      totalMoveCount: moves,
      xMomentum: xMomentum,
      oMomentum: oMomentum,
      hotZoneClaimedZone: hotZoneClaimedZone,
      hotZoneClaimedEpoch: hotZoneClaimedEpoch,
    );
  }

  GameState get result => GameEngine.play(initialState, bestMove);
  int get basePoints => result.lastMoveBasePoints;
  int get bonusPoints => result.lastMoveBonusPoints;
  int get totalPoints => basePoints + bonusPoints;

  /// A move is graded by its tactical value, not by matching one magic cell.
  /// Excellent moves meet the primary objective; good moves preserve a useful
  /// tactical outcome; scoring alternatives receive partial credit.
  int qualityFor(int cell) {
    if (cell == bestMove) return 3;
    if (goodMoves.contains(cell)) return 2;
    if (cell < 0 || cell >= GameEngine.cells || initialState.board[cell] != null) {
      return 0;
    }
    final result = GameEngine.play(initialState, cell);
    return result.lastMoveBasePoints > 0 ? 1 : 0;
  }

  static const all = <TrainingPuzzle>[
    TrainingPuzzle(
      id: 'hot-zone',
      title: 'CLAIM THE HOT ZONE',
      goal: 'Score while capturing the active zone.',
      xCells: [0, 1],
      oCells: [12, 13],
      turn: Mark.x,
      bestMove: 2,
      hint: 'Look at the two X marks in the top row. The highlighted zone covers the top-left 3×3.',
      explanation: 'The third cell completes a new X triple inside the active Hot Zone: 1 base point plus the 2-point zone claim.',
      tier: TrainingTier.beginner,
      moves: 4,
    ),
    TrainingPuzzle(
      id: 'defence',
      title: 'STOP THE BREAKTHROUGH',
      goal: 'Deny an immediate scoring window.',
      xCells: [0, 12],
      oCells: [52, 53],
      turn: Mark.x,
      bestMove: 54,
      hint: 'Read O’s two adjacent marks on row 4. Which empty cell completes their triple?',
      explanation: 'Cell 55 blocks O’s immediate scoring window. The best defence removes the opponent’s guaranteed point.',
      tier: TrainingTier.beginner,
      moves: 4,
    ),
    TrainingPuzzle(
      id: 'line-builder',
      title: 'READ THE OPEN LINE',
      goal: 'Find a clean scoring move before the board gets crowded.',
      xCells: [37, 38],
      oCells: [0, 12],
      turn: Mark.x,
      bestMove: 39,
      goodMoves: [36],
      hint: 'Inspect the row containing X at cells 38 and 39. The line can be completed at either end.',
      explanation: 'Completing either end of the pair scores. The right extension is the cleanest continuation; equivalent scoring alternatives still earn credit.',
      tier: TrainingTier.beginner,
      moves: 4,
    ),
    TrainingPuzzle(
      id: 'combo',
      title: 'UNLOCK THE CROSS COMBO',
      goal: 'Complete multiple scoring windows with one placement.',
      xCells: [64, 66, 53, 77],
      oCells: [0, 2, 24, 26],
      turn: Mark.x,
      bestMove: 65,
      hint: 'Inspect the empty centre between the two horizontal X marks and the two vertical X marks.',
      explanation: 'The centre placement completes horizontal and vertical windows: 2 base points plus the +1 Combo bonus.',
      tier: TrainingTier.advanced,
      moves: 8,
      hotZoneClaimedZone: 0,
      hotZoneClaimedEpoch: 0,
    ),
    TrainingPuzzle(
      id: 'momentum',
      title: 'KEEP THE MOMENTUM',
      goal: 'Convert a scoring streak into a larger bonus.',
      xCells: [60, 61],
      oCells: [0, 12],
      turn: Mark.x,
      bestMove: 62,
      goodMoves: [59],
      hint: 'Your streak is already at two consecutive scoring turns. Find a move that scores again.',
      explanation: 'This is the third consecutive scoring turn: 1 base point plus the +2 Momentum bonus.',
      tier: TrainingTier.advanced,
      moves: 8,
      xMomentum: 2,
      hotZoneClaimedZone: 0,
      hotZoneClaimedEpoch: 0,
    ),
    TrainingPuzzle(
      id: 'crossfire',
      title: 'THE CROSS-FIRE',
      goal: 'Choose the move that completes two independent scoring lines.',
      xCells: [40, 42, 29, 53],
      oCells: [0, 2, 24, 26],
      turn: Mark.x,
      bestMove: 41,
      hint: 'Trace both the horizontal pair and the vertical pair. They intersect at one empty square.',
      explanation: 'The intersection completes two scoring windows at once. The Combo bonus rewards creating both lines with one move.',
      tier: TrainingTier.master,
      moves: 8,
      hotZoneClaimedZone: 0,
      hotZoneClaimedEpoch: 0,
    ),
    TrainingPuzzle(
      id: 'zone-momentum',
      title: 'TEMPO IN THE HOT ZONE',
      goal: 'Stack a scoring streak with a zone capture.',
      xCells: [0, 1, 12, 24],
      oCells: [100, 112],
      turn: Mark.x,
      bestMove: 2,
      hint: 'The top row is a scoring window inside the active zone. Your streak is one move away from its next tier.',
      explanation: 'The move scores inside the active Hot Zone and continues Momentum: base point, zone claim and streak bonus.',
      tier: TrainingTier.master,
      moves: 4,
      xMomentum: 1,
    ),
  ];

  static List<TrainingPuzzle> inTier(TrainingTier tier) =>
      all.where((puzzle) => puzzle.tier == tier).toList(growable: false);
}

/// Public catalogue facade used by the Academy UI and its tests.
class TrainingPuzzles {
  static const List<TrainingPuzzle> all = TrainingPuzzle.all;

  static List<TrainingPuzzle> inTier(TrainingTier tier) =>
      TrainingPuzzle.inTier(tier);
}
