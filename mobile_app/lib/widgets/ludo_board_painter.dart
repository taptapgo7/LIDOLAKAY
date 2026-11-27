import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/constants/board_coordinates.dart';
import '../core/theme/board_themes.dart';

class LudoBoardPainter extends CustomPainter {
  final BoardThemeConfig theme;

  LudoBoardPainter({required this.theme});

  Color _lighten(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl.withLightness((hsl.lightness + amount).clamp(0.0, 1.0)).toColor();
  }

  Color _darken(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0)).toColor();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 15.0;

    // 1. Fon tablo a ak pwofondè
    final bgRect = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawRect(
      bgRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_lighten(theme.boardBackground, 0.05), _darken(theme.boardBackground, 0.08)],
        ).createShader(bgRect),
    );

    // 2. Kaz chemen prensipal la an 3D ak bizo (bevel)
    for (int i = 0; i < BoardCoordinates.globalTrack.length; i++) {
      final pos = BoardCoordinates.globalTrack[i];
      final rect = Rect.fromLTWH(pos.dx * cell, pos.dy * cell, cell, cell);
      Color fill = theme.tileFill;
      if (i == 0) {
        fill = theme.redColor;
      } else if (i == 13) {
        fill = theme.blueColor;
      } else if (i == 26) {
        fill = theme.yellowColor;
      } else if (i == 39) {
        fill = theme.greenColor;
      } else if (BoardCoordinates.safeGlobalIndices.contains(i)) {
        fill = theme.safeTileColor;
      }

      _draw3DTile(canvas, rect, fill);

      if (BoardCoordinates.safeGlobalIndices.contains(i)) {
        final isStartTile = i == 0 || i == 13 || i == 26 || i == 39;
        _draw3DStar(
          canvas,
          rect.center,
          cell * 0.31,
          isStartTile ? Colors.white : const Color(0xFFFFC107),
        );
      }
    }

    // 3. Chemen lakay 4 koulè yo an 3D
    _drawHomeStretch3D(canvas, cell, 'RED', theme.redColor);
    _drawHomeStretch3D(canvas, cell, 'BLUE', theme.blueColor);
    _drawHomeStretch3D(canvas, cell, 'YELLOW', theme.yellowColor);
    _drawHomeStretch3D(canvas, cell, 'GREEN', theme.greenColor);

    // 4. 4 Baz Kwen yo an 3D VIP
    _drawBaseBox3D(canvas, cell, 0, 0, theme.redColor, 'RED');
    _drawBaseBox3D(canvas, cell, 9, 0, theme.blueColor, 'BLUE');
    _drawBaseBox3D(canvas, cell, 9, 9, theme.yellowColor, 'YELLOW');
    _drawBaseBox3D(canvas, cell, 0, 9, theme.greenColor, 'GREEN');

    // 5. Sant 4 Triyang 3D + Meday Lò Santral
    _drawCenterTriangles3D(canvas, cell);

    // 6. Bòdi Lò 3D Doub-Kouch toutotou tablo a
    final outerGold = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFF59D), Color(0xFFFFD11A), Color(0xFFB27A00), Color(0xFFFFE047)],
      ).createShader(bgRect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5;
    canvas.drawRect(Rect.fromLTWH(2.25, 2.25, size.width - 4.5, size.height - 4.5), outerGold);

    canvas.drawRect(
      Rect.fromLTWH(5.0, 5.0, size.width - 10.0, size.height - 10.0),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  void _draw3DTile(Canvas canvas, Rect rect, Color baseColor) {
    final light = _lighten(baseColor, 0.12);
    final dark = _darken(baseColor, 0.12);

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [light, baseColor, dark],
        ).createShader(rect),
    );

    // Limyè bizo anlè & agòch
    final bevelLight = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..strokeWidth = 1.1;
    canvas.drawLine(rect.topLeft, rect.topRight, bevelLight);
    canvas.drawLine(rect.topLeft, rect.bottomLeft, bevelLight);

    // Lonbraj bizo anba & adwat
    final bevelDark = Paint()
      ..color = Colors.black.withValues(alpha: 0.25)
      ..strokeWidth = 1.1;
    canvas.drawLine(rect.bottomLeft, rect.bottomRight, bevelDark);
    canvas.drawLine(rect.topRight, rect.bottomRight, bevelDark);
  }

  void _drawHomeStretch3D(Canvas canvas, double cell, String colorKey, Color color) {
    final tiles = BoardCoordinates.homeStretch[colorKey]!;
    for (int i = 0; i < 5; i++) {
      final pos = tiles[i];
      final rect = Rect.fromLTWH(pos.dx * cell, pos.dy * cell, cell, cell);
      _draw3DTile(canvas, rect, color);
    }
  }

  void _drawBaseBox3D(Canvas canvas, double cell, double startX, double startY, Color color, String colorKey) {
    final outerRect = Rect.fromLTWH(startX * cell, startY * cell, cell * 6, cell * 6);
    final light = _lighten(color, 0.16);
    final dark = _darken(color, 0.24);

    canvas.drawRect(
      outerRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [light, color, dark],
        ).createShader(outerRect),
    );

    // Kad Lò anndan baz la
    final innerRect = Rect.fromLTWH((startX + 0.9) * cell, (startY + 0.9) * cell, cell * 4.2, cell * 4.2);
    final innerRRect = RRect.fromRectAndRadius(innerRect, Radius.circular(cell * 0.65));

    // Lonbraj pwofon anba bwat blan an
    canvas.drawRRect(
      innerRRect.shift(const Offset(2, 3)),
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );

    canvas.drawRRect(
      innerRRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, _darken(theme.tileFill, 0.06)],
        ).createShader(innerRect),
    );

    canvas.drawRRect(
      innerRRect,
      Paint()
        ..color = const Color(0xFFFFD11A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // 4 Sokle 3D pou pyon yo nan baz la
    final spots = BoardCoordinates.baseSpots[colorKey]!;
    for (final spot in spots) {
      final center = Offset((spot.dx + 0.5) * cell, (spot.dy + 0.5) * cell);
      final spotRadius = cell * 0.45;
      final spotRect = Rect.fromCircle(center: center, radius: spotRadius);

      canvas.drawCircle(
        center.translate(1.5, 2.0),
        spotRadius,
        Paint()..color = Colors.black.withValues(alpha: 0.22),
      );

      canvas.drawCircle(
        center,
        spotRadius,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.3, -0.3),
            colors: [light, color, dark],
          ).createShader(spotRect),
      );

      canvas.drawCircle(
        center,
        spotRadius * 0.72,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      );
    }
  }

  void _drawCenterTriangles3D(Canvas canvas, double cell) {
    final left = 6 * cell;
    final top = 6 * cell;
    final right = 9 * cell;
    final bottom = 9 * cell;
    final center = Offset(7.5 * cell, 7.5 * cell);
    final boxRect = Rect.fromLTRB(left, top, right, bottom);

    void tri3D(Offset a, Offset b, Color c) {
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..lineTo(center.dx, center.dy)
        ..close();

      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_lighten(c, 0.16), c, _darken(c, 0.22)],
          ).createShader(boxRect),
      );

      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFFFFD11A).withValues(alpha: 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }

    tri3D(Offset(left, top), Offset(left, bottom), theme.redColor);
    tri3D(Offset(left, top), Offset(right, top), theme.blueColor);
    tri3D(Offset(right, top), Offset(right, bottom), theme.yellowColor);
    tri3D(Offset(left, bottom), Offset(right, bottom), theme.greenColor);

    // Meday Lò Santral 3D nan mitan nèt
    final medalRadius = cell * 0.56;
    final medalRect = Rect.fromCircle(center: center, radius: medalRadius);

    canvas.drawCircle(
      center.translate(1.5, 2.5),
      medalRadius,
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );

    canvas.drawCircle(
      center,
      medalRadius,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.35),
          colors: [Color(0xFFFFF9C4), Color(0xFFFFD11A), Color(0xFFB27A00)],
        ).createShader(medalRect),
    );

    canvas.drawCircle(
      center,
      medalRadius,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    _draw3DStar(canvas, center, medalRadius * 0.58, const Color(0xFF06237A));
  }

  void _draw3DStar(Canvas canvas, Offset center, double radius, Color color) {
    Path buildStarPath(Offset c, double rOuter) {
      final path = Path();
      for (int i = 0; i < 10; i++) {
        final r = i.isEven ? rOuter : rOuter * 0.45;
        final angle = (i * math.pi / 5) - math.pi / 2;
        final x = c.dx + r * math.cos(angle);
        final y = c.dy + r * math.sin(angle);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();
      return path;
    }

    // Lonbraj etwal la
    canvas.drawPath(
      buildStarPath(center.translate(1.0, 1.4), radius),
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );

    // Etwal prensipal la
    canvas.drawPath(
      buildStarPath(center, radius),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant LudoBoardPainter oldDelegate) => oldDelegate.theme.id != theme.id;
}