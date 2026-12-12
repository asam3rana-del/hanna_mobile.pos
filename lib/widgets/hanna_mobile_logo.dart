import 'package:flutter/material.dart';

/// Hanna Software Series — Mobile ka HD logo (app icon jaisa, series ka andaaz): orange background,
/// patli gold ring, gold "H" ke do sutoon, beech mein smartphone (cream body, gehri screen par gold signal).
/// Asal design: app_icon/hanna_mobile_icon.svg (512 x 512) — yahan usi naap se CustomPaint.
class HannaMobileLogo extends StatelessWidget {
  const HannaMobileLogo({super.key, this.size = 64, this.glow = false});

  final double size;

  /// Gold chamak (hero / license / about par).
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.22),
        boxShadow: [
          if (glow) BoxShadow(color: const Color(0xFFE3B861).withValues(alpha: 0.35), blurRadius: size * 0.4),
          BoxShadow(color: Colors.black.withValues(alpha: 0.28), blurRadius: size * 0.12, offset: Offset(0, size * 0.04)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.22),
        child: CustomPaint(size: Size.square(size), painter: const _LogoPainter()),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter();

  Paint _vgrad(Rect r, List<Color> colors, [List<double>? stops]) => Paint()
    ..isAntiAlias = true
    ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors, stops: stops)
        .createShader(r);

  void _shadowPath(Canvas canvas, Path p) {
    canvas.drawPath(
      p.shift(const Offset(0, 5)),
      Paint()
        ..isAntiAlias = true
        ..color = Colors.black.withValues(alpha: 0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 512, size.height / 512);
    const full = Rect.fromLTWH(0, 0, 512, 512);

    // Background: orange radial (Hanna series: har app ka apna rang)
    canvas.drawRect(
      full,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -0.24),
          radius: 0.75,
          colors: [Color(0xFFF07A24), Color(0xFFA9410A), Color(0xFF3A1404)],
          stops: [0, 0.6, 1],
        ).createShader(full),
    );

    // Patli gold ring
    canvas.drawCircle(
      const Offset(256, 256),
      222,
      Paint()
        ..isAntiAlias = true
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFBE7A6), Color(0xFFE1B45A), Color(0xFFB98632), Color(0xFFF3D58C)],
          stops: [0, 0.45, 0.75, 1],
        ).createShader(const Rect.fromLTWH(34, 34, 444, 444)),
    );

    // Gold "H" sutoon
    final left = Path()
      ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(136, 124, 60, 264), const Radius.circular(30)));
    final right = Path()
      ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(316, 124, 60, 264), const Radius.circular(30)));
    const goldV = [Color(0xFFFCEBB3), Color(0xFFDDAE52), Color(0xFFA9772A)];
    _shadowPath(canvas, left);
    _shadowPath(canvas, right);
    canvas.drawPath(left, _vgrad(left.getBounds(), goldV, const [0, 0.5, 1]));
    canvas.drawPath(right, _vgrad(right.getBounds(), goldV, const [0, 0.5, 1]));

    // Beech mein smartphone
    final body = phoneBodyPath();
    _shadowPath(canvas, body);
    canvas.drawPath(body, _vgrad(body.getBounds(), const [Color(0xFFFFFBF5), Color(0xFFEAD9C6)]));
    final screen = phoneScreenPath();
    canvas.drawPath(
      screen,
      Paint()
        ..isAntiAlias = true
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF5A2207), Color(0xFF1E0B03)],
        ).createShader(screen.getBounds()),
    );
    final trim = Paint()
      ..isAntiAlias = true
      ..color = const Color(0xFFB99A6A);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(244, 179, 24, 5), const Radius.circular(2.5)), trim);
    canvas.drawCircle(const Offset(256, 330), 4.2, trim);

    // Screen par gold signal
    final sig = Paint()
      ..isAntiAlias = true
      ..color = const Color(0xFFE9BE63)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(Path()..moveTo(241, 262)..quadraticBezierTo(256, 247, 271, 262), sig);
    canvas.drawPath(Path()..moveTo(232, 251)..quadraticBezierTo(256, 228, 280, 251), sig);
    canvas.drawCircle(const Offset(256, 273), 6, Paint()..isAntiAlias = true..color = const Color(0xFFE9BE63));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LogoPainter old) => false;
}

/// Mobile ki body (512 x 512 icon ke naap mein).
Path phoneBodyPath() => Path()
  ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(216, 172, 80, 168), const Radius.circular(16)));

/// Mobile ki screen (512 x 512 icon ke naap mein).
Path phoneScreenPath() => Path()
  ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(224, 190, 64, 130), const Radius.circular(6)));

/// Chhota ek-rang mobile (cards, watermark).
class MobileMark extends StatelessWidget {
  const MobileMark({super.key, this.size = 24, this.color = const Color(0xFFD35F12)});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size, size * 1.6), painter: _MobileMarkPainter(color));
}

class _MobileMarkPainter extends CustomPainter {
  const _MobileMarkPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Nishaan ka dabba: x 216..296, y 172..340 (80 x 168).
    final k = size.width / 80;
    canvas.save();
    canvas.translate(0, (size.height - 168 * k) / 2);
    canvas.scale(k);
    canvas.translate(-216, -172);
    final body = phoneBodyPath()..fillType = PathFillType.evenOdd;
    body.addPath(phoneScreenPath(), Offset.zero);
    canvas.drawPath(body, Paint()..isAntiAlias = true..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MobileMarkPainter old) => old.color != color;
}
