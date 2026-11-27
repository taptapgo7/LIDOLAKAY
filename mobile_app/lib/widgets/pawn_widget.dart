import 'package:flutter/material.dart';

class PawnWidget extends StatelessWidget {
  final Color color;
  final double size;
  final bool isSelectable;
  final VoidCallback? onTap;

  const PawnWidget({
    super.key,
    required this.color,
    required this.size,
    required this.isSelectable,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isSelectable ? onTap : null,
      child: AnimatedScale(
        scale: isSelectable ? 1.14 : 1.0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        child: SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _Pawn3DPainter(
              color: color,
              isSelectable: isSelectable,
            ),
          ),
        ),
      ),
    );
  }
}

class _Pawn3DPainter extends CustomPainter {
  final Color color;
  final bool isSelectable;

  _Pawn3DPainter({
    required this.color,
    required this.isSelectable,
  });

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
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;

    final lightColor = _lighten(color, 0.26);
    final darkColor = _darken(color, 0.28);
    final deepColor = _darken(color, 0.42);

    // 1. Halo Lò briyan lè pyon an ka jwe
    if (isSelectable) {
      final glowRect = Rect.fromCenter(center: Offset(cx, h * 0.68), width: w * 1.15, height: h * 0.62);
      canvas.drawOval(
        glowRect,
        Paint()
          ..color = const Color(0xFFFFD700).withValues(alpha: 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawOval(
        glowRect,
        Paint()
          ..color = const Color(0xFFFFE047)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }

    // 2. Lonbraj atè anba pyon 3D a
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx + w * 0.04, h * 0.86), width: w * 0.82, height: h * 0.28),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.48)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );

    // 3. Sokle / Baz 3D pyon an (kouch anba fonse + kouch anlè klere)
    final baseBottomRect = Rect.fromCenter(center: Offset(cx, h * 0.80), width: w * 0.78, height: h * 0.28);
    canvas.drawOval(
      baseBottomRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [deepColor, color, deepColor],
        ).createShader(baseBottomRect),
    );

    final baseTopRect = Rect.fromCenter(center: Offset(cx, h * 0.75), width: w * 0.74, height: h * 0.24);
    canvas.drawOval(
      baseTopRect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.4),
          colors: [lightColor, color, darkColor],
        ).createShader(baseTopRect),
    );

    // Bòdi lò oswa blan sou sokle a
    canvas.drawOval(
      baseTopRect,
      Paint()
        ..color = isSelectable ? const Color(0xFFFFE047) : Colors.white.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // 4. Kò konik eskilti 3D pyon an
    final bodyPath = Path()
      ..moveTo(cx - w * 0.29, h * 0.74)
      ..quadraticBezierTo(cx - w * 0.14, h * 0.52, cx - w * 0.13, h * 0.36)
      ..lineTo(cx + w * 0.13, h * 0.36)
      ..quadraticBezierTo(cx + w * 0.14, h * 0.52, cx + w * 0.29, h * 0.74)
      ..close();

    final bodyBounds = Rect.fromLTWH(cx - w * 0.30, h * 0.34, w * 0.60, h * 0.42);
    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [lightColor, color, darkColor, deepColor],
          stops: const [0.0, 0.35, 0.78, 1.0],
        ).createShader(bodyBounds),
    );

    // Ti kolye lò / blan nan kou pyon an
    final collarRect = Rect.fromCenter(center: Offset(cx, h * 0.38), width: w * 0.34, height: h * 0.10);
    canvas.drawOval(
      collarRect,
      Paint()..color = isSelectable ? const Color(0xFFFFD11A) : Colors.white.withValues(alpha: 0.85),
    );

    // 5. Tèt esferik 3D pyon an
    final headCenter = Offset(cx, h * 0.24);
    final headRadius = w * 0.22;
    final headRect = Rect.fromCircle(center: headCenter, radius: headRadius);

    canvas.drawCircle(
      headCenter,
      headRadius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.38, -0.42),
          radius: 0.95,
          colors: [Colors.white, lightColor, color, deepColor],
          stops: const [0.0, 0.22, 0.65, 1.0],
        ).createShader(headRect),
    );

    canvas.drawCircle(
      headCenter,
      headRadius,
      Paint()
        ..color = isSelectable ? const Color(0xFFFFE047) : Colors.white.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    // 6. Refleksyon limyè briyan (specular highlight) sou tèt la
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx - headRadius * 0.34, headCenter.dy - headRadius * 0.34), width: headRadius * 0.48, height: headRadius * 0.30),
      Paint()..color = Colors.white.withValues(alpha: 0.78),
    );
  }

  @override
  bool shouldRepaint(covariant _Pawn3DPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.isSelectable != isSelectable;
}