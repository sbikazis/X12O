enum Mark { x, o }
extension MarkInfo on Mark {
  String get symbol => this == Mark.x ? 'X' : 'O';
  Mark get other => this == Mark.x ? Mark.o : Mark.x;
}

class GameState {
  GameState({
    List<Mark?>? board,
    this.turn = Mark.x,
    this.xScore = 0,
    this.oScore = 0,
    this.moves = 0,
    int? totalMoveCount,
    this.finished = false,
    this.lastMove,
    this.xMomentum = 0,
    this.oMomentum = 0,
    this.hotZoneClaimedZone = -1,
    this.hotZoneClaimedEpoch = -1,
    this.hotZoneClaimedBy,
    this.lastMoveBasePoints = 0,
    this.lastMoveBonusPoints = 0,
    List<String> lastMoveEvents = const [],
  })  : board = List<Mark?>.unmodifiable(board ?? List<Mark?>.filled(144, null)),
        totalMoves = totalMoveCount ?? moves,
        lastMoveEvents = List<String>.unmodifiable(lastMoveEvents);

  final List<Mark?> board;
  final Mark turn;
  final int xScore;
  final int oScore;
  final int moves;
  final int totalMoves;
  final bool finished;
  final int? lastMove;

  /// Shared match metadata. It is deterministic and travels with replays.
  final int xMomentum;
  final int oMomentum;
  final int hotZoneClaimedZone;
  final int hotZoneClaimedEpoch;
  final Mark? hotZoneClaimedBy;
  final int lastMoveBasePoints;
  final int lastMoveBonusPoints;
  final List<String> lastMoveEvents;

  int get hotZoneEpoch => totalMoves ~/ 12;
  int get hotZoneIndex => hotZoneEpoch % 16;
  bool get finalClash => board.where((cell) => cell == null).length <= 12;
  int momentumFor(Mark mark) => mark == Mark.x ? xMomentum : oMomentum;

  Mark? get winner {
    if (!finished || xScore == oScore) return null;
    return xScore > oScore ? Mark.x : Mark.o;
  }
}

extension NullableMarkInfo on Mark? {
  String get symbol => this == Mark.x ? 'X' : this == Mark.o ? 'O' : '';
}
