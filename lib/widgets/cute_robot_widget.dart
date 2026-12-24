import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/constants/app_constants.dart';

/// Adorable chubby kawaii companion bot with 3D soft shading, oversized glossy
/// blinking eyes, rosy cheeks, gentle waving hand, and the KESARI logo medallion.
class CuteRobotWidget extends StatefulWidget {
  final Color accentColor;
  final double size;

  const CuteRobotWidget({
    super.key,
    required this.accentColor,
    this.size = 200,
  });

  @override
  State<CuteRobotWidget> createState() => _CuteRobotWidgetState();
}

class _CuteRobotWidgetState extends State<CuteRobotWidget>
    with TickerProviderStateMixin {
  late final AnimationController _floatCtrl;
  late final AnimationController _blinkCtrl;
  late final AnimationController _waveCtrl;
  late final AnimationController _bounceCtrl;
  Timer? _blinkTimer;
  bool _happyEyes = false;

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);

    _blinkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 165),
    );

    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _bounceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    _scheduleBlink();
  }

  void _scheduleBlink() {
    _blinkTimer?.cancel();
    final delay = 2200 + math.Random().nextInt(2400);
    _blinkTimer = Timer(Duration(milliseconds: delay), () async {
      if (!mounted) return;
      await _blinkCtrl.forward();
      if (!mounted) return;
      await _blinkCtrl.reverse();
      if (math.Random().nextBool() && mounted) {
        await Future.delayed(const Duration(milliseconds: 95));
        if (!mounted) return;
        await _blinkCtrl.forward();
        if (!mounted) return;
        await _blinkCtrl.reverse();
      }
      if (mounted) _scheduleBlink();
    });
  }

  void _onTap() {
    HapticFeedback.selectionClick();
    setState(() => _happyEyes = true);
    _bounceCtrl.forward(from: 0);
    Future.delayed(const Duration(milliseconds: 950), () {
      if (mounted) setState(() => _happyEyes = false);
    });
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _floatCtrl.dispose();
    _blinkCtrl.dispose();
    _waveCtrl.dispose();
    _bounceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = widget.size;

    return GestureDetector(
      onTap: _onTap,
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _floatCtrl,
          _blinkCtrl,
          _waveCtrl,
          _bounceCtrl,
        ]),
        builder: (context, _) {
          final floatY = math.sin(_floatCtrl.value * math.pi) * -8;
          final bounceScale = 1.0 + math.sin(_bounceCtrl.value * math.pi) * 0.09;
          final headTilt = math.sin(_floatCtrl.value * math.pi) * 0.035;

          return SizedBox(
            width: s,
            height: s * 1.12,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Soft ambient halo glow
                Container(
                  width: s * 0.78,
                  height: s * 0.78,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        widget.accentColor.withValues(alpha: isDark ? 0.24 : 0.16),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),

                // Breathing floor shadow
                Positioned(
                  bottom: s * 0.03,
                  child: Container(
                    width: s * (0.44 - _floatCtrl.value * 0.06),
                    height: 11,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(100),
                      color: (isDark ? Colors.black : Colors.black26)
                          .withValues(alpha: isDark ? 0.52 : 0.14),
                    ),
                  ),
                ),

                // Floating bot body
                Transform.translate(
                  offset: Offset(0, floatY),
                  child: Transform.scale(
                    scale: bounceScale,
                    child: SizedBox(
                      width: s,
                      height: s,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: Size(s, s),
                            painter: _ChibiBotPainter(
                              isDark: isDark,
                              accentColor: widget.accentColor,
                              blinkProgress: _blinkCtrl.value,
                              happyEyes: _happyEyes,
                              waveValue: _waveCtrl.value,
                              headTilt: headTilt,
                            ),
                          ),
                          // Crisp KESARI logo medallion on the tummy
                          Positioned(
                            top: s * 0.695,
                            child: Container(
                              width: s * 0.19,
                              height: s * 0.19,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: widget.accentColor.withValues(alpha: 0.85),
                                  width: 2.0,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: widget.accentColor.withValues(alpha: 0.32),
                                    blurRadius: 10,
                                  ),
                                ],
                              ),
                              clipBehavior: Clip.antiAlias,
                              padding: const EdgeInsets.all(4),
                              child: Image.asset(
                                AppConstants.logoPath,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.bolt_rounded,
                                  size: s * 0.1,
                                  color: widget.accentColor,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ChibiBotPainter extends CustomPainter {
  final bool isDark;
  final Color accentColor;
  final double blinkProgress;
  final bool happyEyes;
  final double waveValue;
  final double headTilt;

  _ChibiBotPainter({
    required this.isDark,
    required this.accentColor,
    required this.blinkProgress,
    required this.happyEyes,
    required this.waveValue,
    required this.headTilt,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final shellTop = isDark ? const Color(0xFFF7F7FA) : const Color(0xFFFFFFFF);
    final shellBottom = isDark ? const Color(0xFFD5D7E0) : const Color(0xFFE7E9F0);
    final visorTop = const Color(0xFF232533);
    final visorBottom = const Color(0xFF0E0F17);

    // Chubby rounded pear/bean body
    final bodyRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.77),
      width: w * 0.44,
      height: h * 0.33,
    );
    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [shellTop, shellBottom],
      ).createShader(bodyRect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bodyRect, Radius.circular(w * 0.2)),
      bodyPaint,
    );

    // Cute left resting flipper arm
    final leftArmRect = Rect.fromCenter(
      center: Offset(w * 0.245, h * 0.74),
      width: w * 0.11,
      height: h * 0.17,
    );
    canvas.save();
    canvas.translate(leftArmRect.center.dx, leftArmRect.top + 8);
    canvas.rotate(0.28);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, leftArmRect.height * 0.35), width: leftArmRect.width, height: leftArmRect.height),
        Radius.circular(w * 0.06),
      ),
      bodyPaint,
    );
    canvas.restore();

    // Cute right gently waving arm!
    final rightPivot = Offset(w * 0.74, h * 0.71);
    final waveAngle = -0.75 + math.sin(waveValue * math.pi) * -0.45;
    canvas.save();
    canvas.translate(rightPivot.dx, rightPivot.dy);
    canvas.rotate(waveAngle);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w * 0.04, h * 0.04), width: w * 0.11, height: h * 0.17),
        Radius.circular(w * 0.06),
      ),
      bodyPaint,
    );
    canvas.restore();

    // Tiny cute feet
    final footPaint = Paint()..color = accentColor;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.41, h * 0.92), width: w * 0.12, height: h * 0.06),
      footPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.59, h * 0.92), width: w * 0.12, height: h * 0.06),
      footPaint,
    );

    // Head group with subtle playful tilt
    canvas.save();
    canvas.translate(w * 0.5, h * 0.41);
    canvas.rotate(headTilt);
    canvas.translate(-w * 0.5, -h * 0.41);

    // Tiny curved antenna sprout with glowing orb
    final stemPaint = Paint()
      ..color = shellBottom
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;
    final stemPath = Path()
      ..moveTo(w * 0.5, h * 0.18)
      ..quadraticBezierTo(w * 0.53, h * 0.11, w * 0.56, h * 0.09);
    canvas.drawPath(stemPath, stemPaint);

    canvas.drawCircle(
      Offset(w * 0.565, h * 0.085),
      w * 0.06,
      Paint()..color = accentColor.withValues(alpha: 0.35),
    );
    canvas.drawCircle(
      Offset(w * 0.565, h * 0.085),
      w * 0.036,
      Paint()..color = accentColor,
    );
    canvas.drawCircle(
      Offset(w * 0.555, h * 0.075),
      w * 0.012,
      Paint()..color = Colors.white.withValues(alpha: 0.8),
    );

    // Cute rounded cat-ear headphones
    final earPaint = Paint()..color = accentColor;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.21, h * 0.4), width: w * 0.11, height: h * 0.18),
      earPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.79, h * 0.4), width: w * 0.11, height: h * 0.18),
      earPaint,
    );

    // Big adorable rounded marshmallow head (3D gradient)
    final headRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.39),
      width: w * 0.58,
      height: h * 0.44,
    );
    final headPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.45),
        radius: 1.25,
        colors: [shellTop, shellBottom],
      ).createShader(headRect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(headRect, Radius.circular(w * 0.24)),
      headPaint,
    );

    // Subtle glossy forehead highlight
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.38, h * 0.245), width: w * 0.14, height: h * 0.045),
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );

    // Rounded dark glassy face screen
    final visorRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.405),
      width: w * 0.44,
      height: h * 0.27,
    );
    final visorPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [visorTop, visorBottom],
      ).createShader(visorRect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(visorRect, Radius.circular(w * 0.14)),
      visorPaint,
    );

    // Soft rosy kawaii cheeks
    final cheekPaint = Paint()..color = const Color(0xFFFF8A9B).withValues(alpha: 0.42);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.345, h * 0.458), width: w * 0.08, height: h * 0.036),
      cheekPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.655, h * 0.458), width: w * 0.08, height: h * 0.036),
      cheekPaint,
    );

    // Oversized expressive glossy eyes
    final leftEye = Offset(w * 0.405, h * 0.39);
    final rightEye = Offset(w * 0.595, h * 0.39);

    if (happyEyes) {
      final happyPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round;
      for (final c in [leftEye, rightEye]) {
        canvas.drawArc(
          Rect.fromCenter(center: Offset(c.dx, c.dy + 3), width: w * 0.095, height: h * 0.085),
          math.pi + 0.15,
          math.pi - 0.3,
          false,
          happyPaint,
        );
      }
    } else {
      final eyeR = w * 0.056;
      final eyeH = math.max(3.5, eyeR * 2.0 * (1.0 - blinkProgress));

      for (final c in [leftEye, rightEye]) {
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: eyeR * 1.9, height: eyeH),
          Radius.circular(eyeH / 2),
        );
        canvas.drawRRect(rect, Paint()..color = Colors.white);

        if (blinkProgress < 0.35) {
          // Cute dark pupil inside with big dual catchlights
          canvas.drawCircle(
            Offset(c.dx, c.dy + eyeR * 0.08),
            eyeR * 0.68,
            Paint()..color = const Color(0xFF141824),
          );
          canvas.drawCircle(
            Offset(c.dx - eyeR * 0.24, c.dy - eyeR * 0.22),
            eyeR * 0.34,
            Paint()..color = Colors.white,
          );
          canvas.drawCircle(
            Offset(c.dx + eyeR * 0.26, c.dy + eyeR * 0.24),
            eyeR * 0.16,
            Paint()..color = accentColor.withValues(alpha: 0.9),
          );
        }
      }
    }

    // Sweet tiny smile
    final mouthPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.452), width: w * 0.085, height: h * 0.04),
      0.2,
      math.pi - 0.4,
      false,
      mouthPaint,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ChibiBotPainter oldDelegate) {
    return oldDelegate.blinkProgress != blinkProgress ||
        oldDelegate.happyEyes != happyEyes ||
        oldDelegate.waveValue != waveValue ||
        oldDelegate.headTilt != headTilt ||
        oldDelegate.isDark != isDark ||
        oldDelegate.accentColor != accentColor;
  }
}
