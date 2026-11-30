import 'game_engine.dart';
import 'game_state.dart';

class TrainingPuzzle {
  const TrainingPuzzle({required this.id, required this.title, required this.goal, required this.xCells, required this.oCells, required this.turn, required this.bestMove, required this.hint, required this.explanation, this.moves = 0, this.xMomentum = 0, this.oMomentum = 0, this.hotZoneClaimedZone = -1, this.hotZoneClaimedEpoch = -1});
  final String id, title, goal, hint, explanation;
  final List<int> xCells, oCells;
  final Mark turn;
  final int bestMove, moves, xMomentum, oMomentum, hotZoneClaimedZone, hotZoneClaimedEpoch;
  GameState get initialState {
    final board = List<Mark?>.filled(GameEngine.cells, null);
    for (final cell in xCells) { board[cell] = Mark.x; }
    for (final cell in oCells) { board[cell] = Mark.o; }
    return GameState(board: board, turn: turn, moves: moves, totalMoveCount: moves, xMomentum: xMomentum, oMomentum: oMomentum, hotZoneClaimedZone: hotZoneClaimedZone, hotZoneClaimedEpoch: hotZoneClaimedEpoch);
  }
  GameState get result => GameEngine.play(initialState, bestMove);
  int get basePoints => result.lastMoveBasePoints;
  int get bonusPoints => result.lastMoveBonusPoints;
  int get totalPoints => basePoints + bonusPoints;
}

abstract final class TrainingPuzzles {
  static const all = <TrainingPuzzle>[
    TrainingPuzzle(id: 'hot-zone', title: 'CLAIM THE HOT ZONE', goal: 'Find the move that scores and captures the active zone.', xCells: [0, 1], oCells: [12, 13], turn: Mark.x, bestMove: 2, moves: 4, hint: 'Look at the two X marks in the top row. The highlighted zone covers the top-left 3×3.', explanation: 'The third cell completes a new X triple inside the active Hot Zone. You earn 1 base point plus the 2-point zone claim: 3 points total.'),
    TrainingPuzzle(id: 'defence', title: 'STOP THE BREAKTHROUGH', goal: 'Prevent O from completing its next scoring window.', xCells: [0, 12], oCells: [52, 53], turn: Mark.x, bestMove: 54, moves: 4, hint: 'Read O’s two adjacent marks on row 4. Which empty cell completes their triple?', explanation: 'Cell 55 blocks O’s immediate scoring window. If you play elsewhere, O can take it next turn and score. Denying the point is the strongest reply.'),
    TrainingPuzzle(id: 'combo', title: 'UNLOCK THE CROSS COMBO', goal: 'Find the single placement that completes multiple windows.', xCells: [64, 66, 53, 77], oCells: [0, 2, 24, 26], turn: Mark.x, bestMove: 65, moves: 8, hotZoneClaimedZone: 0, hotZoneClaimedEpoch: 0, hint: 'Inspect the empty centre between the two horizontal X marks and the two vertical X marks.', explanation: 'The centre placement completes both a horizontal and a vertical scoring window: 2 base points plus the +1 Combo bonus, for 3 total.'),
    TrainingPuzzle(id: 'momentum', title: 'KEEP THE MOMENTUM', goal: 'Convert your scoring streak into a larger bonus.', xCells: [60, 61], oCells: [0, 12], turn: Mark.x, bestMove: 62, moves: 8, xMomentum: 2, hotZoneClaimedZone: 0, hotZoneClaimedEpoch: 0, hint: 'Your streak is already at two consecutive scoring turns. Find the move that scores again.', explanation: 'The third cell completes the triple. This is the third consecutive scoring turn, so you earn 1 base point plus the +2 Momentum bonus: 3 points total.'),
  ];
}
