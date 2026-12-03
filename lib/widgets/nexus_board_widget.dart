import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../app.dart';
import '../game/nexus/nexus_engine.dart';
import '../game/nexus/nexus_state.dart';
import '../game/nexus/nexus_types.dart';

class NexusBoardWidget extends StatelessWidget {
  const NexusBoardWidget({
    super.key,
    required this.state,
    required this.onCellTap,
    this.selectedCell,
    this.legalTargets = const {},
  });

  final NexusState state;
  final ValueChanged<HexCoord> onCellTap;
  final HexCoord? selectedCell;
  final Set<HexCoord> legalTargets;

  String _cellDescription(HexCoord cell) {
    final node = state.nodes[cell];
    final type = cell == const HexCoord(0, 0)
        ? 'central Nexus Relay'
        : NexusBoard.isRelay(cell)
            ? 'Relay'
            : NexusBoard.isAnchor(cell)
                ? 'Anchor'
                : 'outer cell';
    final occupancy = node == null ? 'empty' : '${node.owner.name} node';
    final status = legalTargets.contains(cell)
        ? 'legal target'
        : selectedCell == cell
            ? 'selected source'
            : 'not highlighted';
    return '$type, $occupancy, $status';
  }

  @override
  Widget build(BuildContext context) {
    final connected = {
      for (final player in NexusPlayer.values)
        player: NexusEngine.connectedNodeIds(state, player),
    };
    final painter = _NexusBoardPainter(
      state: state,
      connected: connected,
      selectedCell: selectedCell,
      legalTargets: legalTargets,
    );

    final cellActions = <CustomSemanticsAction, VoidCallback>{
      for (final cell in NexusBoard.cells)
        CustomSemanticsAction(label: 'Select cell ${cell.q}, ${cell.r} — ${_cellDescription(cell)}'):
            () => onCellTap(cell),
    };

    return Semantics(
      container: true,
      explicitChildNodes: false,
      label: 'NEXUS strategy board. 37 hexagonal cells. ${state.nodes.length} deployed nodes. '
          '${state.suppressedRelays.length} suppressed Relays.',
      hint: 'Use custom accessibility actions to select a cell by coordinate.',
      customSemanticsActions: cellActions,
      child: ExcludeSemantics(
        child: AspectRatio(
          aspectRatio: 1.08,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, constraints.maxHeight);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) {
                  final cell = painter.cellAt(details.localPosition, size);
                  if (cell != null) onCellTap(cell);
                },
                child: CustomPaint(
                  painter: painter,
                  size: Size.infinite,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NexusBoardPainter extends CustomPainter {
  _NexusBoardPainter({
    required this.state,
    required this.connected,
    required this.selectedCell,
    required this.legalTargets,
  });

  final NexusState state;
  final Map<NexusPlayer, Set<String>> connected;
  final HexCoord? selectedCell;
  final Set<HexCoord> legalTargets;

  static const _alpha = Palette.cyan;
  static const _beta = Palette.coral;

  double _cellSize(Size size) {
    final widthFit = size.width / (7 * math.sqrt(3));
    final heightFit = size.height / 11;
    return math.min(widthFit, heightFit) * .94;
  }

  Offset _center(HexCoord cell, Size size, double radius) {
    final x = math.sqrt(3) * radius * (cell.q + cell.r / 2);
    final y = 1.5 * radius * cell.r;
    return Offset(size.width / 2 + x, size.height / 2 + y);
  }

  Path _hexagon(Offset center, double radius) {
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final angle = (math.pi / 180) * (60 * i + 30);
      final point = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final radius = _cellSize(size);
    final fill = Paint()..style = PaintingStyle.fill;
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15;

    for (final link in state.tideLinks) {
      final linkedNode = state.nodes.values
          .where((node) => node.id == link.nodeId)
          .firstOrNull;
      final endpointNode = link.connectedNodeId == null
          ? null
          : state.nodes.values
              .where((node) => node.id == link.connectedNodeId)
              .firstOrNull;
      if (linkedNode == null) continue;
      final anchor = NexusBoard.anchors[link.owner]!;
      final endCell = link.connectsToAnchor
          ? anchor
          : endpointNode?.position;
      if (endCell == null) continue;
      final linkPaint = Paint()
        ..color = Palette.cyan.withValues(alpha: .72)
        ..strokeWidth = radius * .055 < 2 ? 2.0 : radius * .055
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
      canvas.drawLine(
        _center(linkedNode.position, size, radius),
        _center(endCell, size, radius),
        linkPaint,
      );
    }

    for (final cell in NexusBoard.cells) {
      final center = _center(cell, size, radius);
      final relay = NexusBoard.isRelay(cell);
      final suppressed = state.suppressedRelays.contains(cell);
      final anchor = NexusBoard.isAnchor(cell);
      final node = state.nodes[cell];
      final selected = cell == selectedCell;
      final legal = legalTargets.contains(cell);
      final ownerColor = node == null
          ? null
          : node.owner == NexusPlayer.alpha
              ? _alpha
              : _beta;

      fill.color = relay
          ? const Color(0xFF18263A)
          : const Color(0xFF0D1726);
      if (anchor) fill.color = const Color(0xFF20233B);
      canvas.drawPath(_hexagon(center, radius * .91), fill);

      border.color = selected
          ? Palette.gold
          : legal
              ? Palette.lime.withValues(alpha: .95)
              : relay
                  ? (suppressed ? Palette.coral : Palette.violet).withValues(alpha: .75)
                  : Palette.line.withValues(alpha: .95);
      border.strokeWidth = selected || legal ? 2.5 : relay ? 1.5 : 1.0;
      canvas.drawPath(_hexagon(center, radius * .91), border);

      if (relay) {
        final glow = Paint()
          ..color = Palette.violet.withValues(alpha: .12)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
        canvas.drawCircle(center, radius * .28, glow);
        final relayPaint = Paint()
          ..color = (suppressed ? Palette.coral : Palette.violet).withValues(alpha: .85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4;
        canvas.drawCircle(center, radius * .23, relayPaint);
        _drawLabel(
          canvas,
          suppressed ? '!' : (cell == const HexCoord(0, 0) ? 'N' : 'R'),
          center.translate(0, radius * .38),
          suppressed ? Palette.coral : Palette.violet,
          radius * .19,
        );
      }

      if (anchor) {
        final anchorPaint = Paint()
          ..color = Palette.gold.withValues(alpha: .9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2;
        canvas.drawCircle(center, radius * .36, anchorPaint);
        _drawLabel(canvas, 'A', center, Palette.gold, radius * .30);
      }

      if (node != null && ownerColor != null) {
        final isConnected = connected[node.owner]!.contains(node.id);
        final halo = Paint()
          ..color = ownerColor.withValues(alpha: isConnected ? .22 : .08)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
        canvas.drawCircle(center, radius * .39, halo);

        final nodeFill = Paint()..color = ownerColor.withValues(alpha: .92);
        canvas.drawCircle(center, radius * .30, nodeFill);

        final nodeBorder = Paint()
          ..color = isConnected ? Colors.white : ownerColor.withValues(alpha: .5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isConnected ? 1.8 : 1.0;
        canvas.drawCircle(center, radius * .30, nodeBorder);

        if (node.shielded) {
          final shield = Paint()
            ..color = node.overcharged ? Palette.gold : Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4;
          canvas.drawCircle(center, radius * .39, shield);
        }
        if (!isConnected) {
          _drawLabel(canvas, '×', center, Colors.white, radius * .35);
        }
      }

      if (legal && node == null) {
        final dot = Paint()..color = Palette.lime.withValues(alpha: .95);
        canvas.drawCircle(center, radius * .075, dot);
      }
    }
  }

  void _drawLabel(
    Canvas canvas,
    String value,
    Offset center,
    Color color,
    double fontSize,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      center.translate(-painter.width / 2, -painter.height / 2),
    );
  }

  HexCoord? cellAt(Offset point, Size size) {
    final radius = _cellSize(size);
    final x = (point.dx - size.width / 2) / (math.sqrt(3) * radius);
    final r = (point.dy - size.height / 2) / (1.5 * radius);
    final q = x - r / 2;

    var cubeX = q;
    var cubeZ = r;
    var cubeY = -cubeX - cubeZ;
    var roundedX = cubeX.roundToDouble();
    var roundedY = cubeY.roundToDouble();
    var roundedZ = cubeZ.roundToDouble();

    final dx = (roundedX - cubeX).abs();
    final dy = (roundedY - cubeY).abs();
    final dz = (roundedZ - cubeZ).abs();
    if (dx > dy && dx > dz) {
      roundedX = -roundedY - roundedZ;
    } else if (dy > dz) {
      roundedY = -roundedX - roundedZ;
    } else {
      roundedZ = -roundedX - roundedY;
    }
    cubeX = roundedX;
    cubeZ = roundedZ;

    final cell = HexCoord(cubeX.toInt(), cubeZ.toInt());
    return NexusBoard.contains(cell) ? cell : null;
  }

  @override
  bool shouldRepaint(covariant _NexusBoardPainter oldDelegate) =>
      oldDelegate.state != state ||
      oldDelegate.selectedCell != selectedCell ||
      oldDelegate.legalTargets != legalTargets;
}
