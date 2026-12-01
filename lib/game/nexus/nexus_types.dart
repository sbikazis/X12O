enum NexusPlayer { alpha, beta }

enum NexusForce { voidForce, tide, nova, life, chaos, chronos }

extension NexusForceInfo on NexusForce {
  String get title => switch (this) {
    NexusForce.voidForce => 'VOID',
    NexusForce.tide => 'TIDE',
    NexusForce.nova => 'NOVA',
    NexusForce.life => 'LIFE',
    NexusForce.chaos => 'CHAOS',
    NexusForce.chronos => 'CHRONOS',
  };
  String get abilityName => switch (this) {
    NexusForce.voidForce => 'DISPLACEMENT',
    NexusForce.tide => 'RECONNECTION',
    NexusForce.nova => 'OVERCHARGE',
    NexusForce.life => 'RESTORATION',
    NexusForce.chaos => 'DISRUPTION',
    NexusForce.chronos => 'ECHO',
  };
  int get energyCost => switch (this) {
    NexusForce.nova => 2,
    NexusForce.voidForce || NexusForce.tide || NexusForce.life ||
    NexusForce.chaos || NexusForce.chronos => 3,
  };
}


extension NexusPlayerInfo on NexusPlayer {
  NexusPlayer get opponent =>
      this == NexusPlayer.alpha ? NexusPlayer.beta : NexusPlayer.alpha;

  String get shortCode => this == NexusPlayer.alpha ? 'A' : 'B';
}

class HexCoord {
  const HexCoord(this.q, this.r);

  final int q;
  final int r;

  static const directions = <HexCoord>[
    HexCoord(1, 0),
    HexCoord(1, -1),
    HexCoord(0, -1),
    HexCoord(-1, 0),
    HexCoord(-1, 1),
    HexCoord(0, 1),
  ];

  Iterable<HexCoord> get neighbors sync* {
    for (final direction in directions) {
      yield HexCoord(q + direction.q, r + direction.r);
    }
  }

  int get distance => (q.abs() + r.abs() + (q + r).abs()) ~/ 2;

  @override
  bool operator ==(Object other) =>
      other is HexCoord && other.q == q && other.r == r;

  @override
  int get hashCode => Object.hash(q, r);

  @override
  String toString() => '($q,$r)';
}

abstract final class NexusBoard {
  static const radius = 3;

  static final List<HexCoord> cells = List.unmodifiable([
    for (var q = -radius; q <= radius; q++)
      for (var r = -radius; r <= radius; r++)
        if (q.abs() <= radius &&
            r.abs() <= radius &&
            (q + r).abs() <= radius)
          HexCoord(q, r),
  ]);

  static final Set<HexCoord> relays = Set.unmodifiable({
    const HexCoord(0, 0),
    const HexCoord(2, 0),
    const HexCoord(0, 2),
    const HexCoord(-2, 2),
    const HexCoord(-2, 0),
    const HexCoord(0, -2),
    const HexCoord(2, -2),
  });

  static const Map<NexusPlayer, HexCoord> anchors = {
    NexusPlayer.alpha: HexCoord(3, 0),
    NexusPlayer.beta: HexCoord(-3, 0),
  };

  static const Map<NexusPlayer, List<HexCoord>> startingNodes = {
    NexusPlayer.alpha: [HexCoord(3, -1), HexCoord(2, -1)],
    NexusPlayer.beta: [HexCoord(-3, 1), HexCoord(-2, 1)],
  };

  static bool contains(HexCoord cell) => cells.contains(cell);

  static bool isRelay(HexCoord cell) => relays.contains(cell);

  static bool isAnchor(HexCoord cell) => anchors.values.contains(cell);

  static bool areAdjacent(HexCoord a, HexCoord b) =>
      a.distanceTo(b) == 1;
}

extension HexCoordDistance on HexCoord {
  int distanceTo(HexCoord other) {
    final dq = q - other.q;
    final dr = r - other.r;
    return (dq.abs() + dr.abs() + (dq + dr).abs()) ~/ 2;
  }
}

class NexusNode {
  const NexusNode({
    required this.id,
    required this.owner,
    required this.position,
    this.shielded = false,
    this.overcharged = false,
  });

  final String id;
  final NexusPlayer owner;
  final HexCoord position;
  final bool shielded;
  final bool overcharged;

  NexusNode copyWith({
    HexCoord? position,
    bool? shielded,
    bool? overcharged,
  }) =>
      NexusNode(
        id: id,
        owner: owner,
        position: position ?? this.position,
        shielded: shielded ?? this.shielded,
        overcharged: overcharged ?? this.overcharged,
      );
}

enum NexusActionKind { deploy, move, strike, fortify, wait }

class NexusAction {
  const NexusAction._({
    required this.kind,
    this.source,
    this.target,
  });

  factory NexusAction.deploy(HexCoord target) =>
      NexusAction._(kind: NexusActionKind.deploy, target: target);

  factory NexusAction.move(HexCoord source, HexCoord target) =>
      NexusAction._(
        kind: NexusActionKind.move,
        source: source,
        target: target,
      );

  factory NexusAction.strike(HexCoord source, HexCoord target) =>
      NexusAction._(
        kind: NexusActionKind.strike,
        source: source,
        target: target,
      );

  factory NexusAction.fortify(HexCoord target) =>
      NexusAction._(kind: NexusActionKind.fortify, target: target);

  factory NexusAction.wait() =>
      const NexusAction._(kind: NexusActionKind.wait);

  final NexusActionKind kind;
  final HexCoord? source;
  final HexCoord? target;
}

class NexusRuleViolation implements Exception {
  const NexusRuleViolation(this.message);

  final String message;

  @override
  String toString() => 'NexusRuleViolation: $message';
}
