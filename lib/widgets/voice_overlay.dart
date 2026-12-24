import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_strings.dart';
import '../providers/settings_provider.dart';
import '../providers/speech_provider.dart';

/// Fullscreen cinematic interactive voice mode with reactive glowing orb and wave rings.
Future<String?> showFullscreenVoiceMode(BuildContext context) {
  HapticFeedback.mediumImpact();
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black.withValues(alpha: 0.72),
    transitionDuration: const Duration(milliseconds: 340),
    pageBuilder: (_, __, ___) => const _FullscreenVoiceView(),
    transitionBuilder: (_, anim, __, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28 * curved.value, sigmaY: 28 * curved.value),
        child: FadeTransition(opacity: curved, child: child),
      );
    },
  );
}

class _FullscreenVoiceView extends ConsumerStatefulWidget {
  const _FullscreenVoiceView();

  @override
  ConsumerState<_FullscreenVoiceView> createState() => _FullscreenVoiceViewState();
}

class _FullscreenVoiceViewState extends ConsumerState<_FullscreenVoiceView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveCtrl;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(speechNotifierProvider.notifier).startListening();
    });
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }

  Future<void> _close({bool send = false}) async {
    final text = ref.read(speechNotifierProvider).recognizedText.trim();
    await ref.read(speechNotifierProvider.notifier).stop();
    if (!mounted) return;
    Navigator.pop(context, (send && text.isNotEmpty) ? text : null);
  }

  @override
  Widget build(BuildContext context) {
    final speech = ref.watch(speechNotifierProvider);
    final settings = ref.watch(settingsNotifierProvider.select((s) => s.settings));
    final strings = AppStrings(settings.language);
    final accent = settings.accentColor;

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.05),
            radius: 1.1,
            colors: [
              accent.withValues(alpha: 0.2),
              const Color(0xFF0A0A0C).withValues(alpha: 0.92),
              const Color(0xFF050507),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 20),
              Text(
                speech.isListening ? strings.tr('listening') : strings.tr('tapToStop'),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.72),
                  letterSpacing: 0.3,
                ),
              ),
              const Spacer(),

              // Reactive glowing orb + concentric harmonic wave rings
              SizedBox(
                width: 260,
                height: 260,
                child: AnimatedBuilder(
                  animation: _waveCtrl,
                  builder: (_, __) {
                    return CustomPaint(
                      painter: _CinematicOrbPainter(
                        phase: _waveCtrl.value,
                        soundLevel: speech.soundLevel,
                        accentColor: accent,
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 28),

              // Live typewriter transcript streaming
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 72),
                  child: Center(
                    child: _LiveTypewriterText(
                      text: speech.recognizedText.isEmpty
                          ? strings.tr('askAnything')
                          : speech.recognizedText,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                        color: speech.recognizedText.isEmpty
                            ? Colors.white.withValues(alpha: 0.35)
                            : Colors.white,
                      ),
                    ),
                  ),
                ),
              ),

              const Spacer(),

              // Bottom circular glass controls (Cancel / Mic / Send)
              Padding(
                padding: const EdgeInsets.only(bottom: 34),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _GlassCircleBtn(
                      icon: Icons.close_rounded,
                      size: 56,
                      bg: Colors.white.withValues(alpha: 0.12),
                      fg: Colors.white,
                      onTap: () => _close(send: false),
                    ),
                    const SizedBox(width: 28),
                    _GlassCircleBtn(
                      icon: speech.isListening ? Icons.stop_rounded : Icons.mic_rounded,
                      size: 72,
                      bg: speech.isListening ? Colors.red.shade600 : accent,
                      fg: Colors.white,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        if (speech.isListening) {
                          ref.read(speechNotifierProvider.notifier).stop();
                        } else {
                          ref.read(speechNotifierProvider.notifier).startListening();
                        }
                      },
                    ),
                    const SizedBox(width: 28),
                    _GlassCircleBtn(
                      icon: Icons.arrow_upward_rounded,
                      size: 56,
                      bg: speech.recognizedText.trim().isNotEmpty
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.12),
                      fg: speech.recognizedText.trim().isNotEmpty
                          ? Colors.black
                          : Colors.white38,
                      onTap: () => _close(send: true),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Centered blurred listening wave modal for inline mic dictation with live letter-by-letter text.
Future<String?> showCenteredMicModal(BuildContext context) {
  HapticFeedback.selectionClick();
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss',
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (_, __, ___) => const _CenteredMicView(),
    transitionBuilder: (_, anim, __, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16 * curved.value, sigmaY: 16 * curved.value),
        child: FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.9, end: 1.0).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );
}

class _CenteredMicView extends ConsumerStatefulWidget {
  const _CenteredMicView();

  @override
  ConsumerState<_CenteredMicView> createState() => _CenteredMicViewState();
}

class _CenteredMicViewState extends ConsumerState<_CenteredMicView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveCtrl;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(speechNotifierProvider.notifier).startListening();
    });
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }

  Future<void> _finish({bool keep = true}) async {
    final text = ref.read(speechNotifierProvider).recognizedText.trim();
    await ref.read(speechNotifierProvider.notifier).stop();
    if (!mounted) return;
    Navigator.pop(context, (keep && text.isNotEmpty) ? text : null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final speech = ref.watch(speechNotifierProvider);
    final settings = ref.watch(settingsNotifierProvider.select((s) => s.settings));
    final strings = AppStrings(settings.language);
    final accent = settings.accentColor;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 26),
        child: Material(
          color: Colors.transparent,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Container(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                decoration: BoxDecoration(
                  color: (isDark ? const Color(0xFF1B1B1F) : Colors.white)
                      .withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.1),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      speech.isListening ? strings.tr('listening') : strings.tr('save'),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: theme.hintColor,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Interactive horizontal wave bars
                    SizedBox(
                      height: 54,
                      child: AnimatedBuilder(
                        animation: _waveCtrl,
                        builder: (_, __) {
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(9, (i) {
                              final t = _waveCtrl.value * 2 * math.pi + i * 0.65;
                              final amp = speech.isListening
                                  ? (0.35 + speech.soundLevel * 0.65)
                                  : 0.15;
                              final h = 10 + (math.sin(t).abs() * 38 * amp);
                              return Container(
                                width: 5,
                                height: h,
                                margin: const EdgeInsets.symmetric(horizontal: 3.5),
                                decoration: BoxDecoration(
                                  color: accent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              );
                            }),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Live letter-by-letter recognized text
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 54, maxHeight: 140),
                      child: SingleChildScrollView(
                        child: _LiveTypewriterText(
                          text: speech.recognizedText.isEmpty
                              ? strings.tr('askAnything')
                              : speech.recognizedText,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w500,
                            height: 1.4,
                            color: speech.recognizedText.isEmpty
                                ? theme.hintColor
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _finish(keep: false),
                            child: Text(strings.tr('cancel')),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => _finish(keep: true),
                            child: Text(strings.tr('save')),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Smoothly types out new recognized characters one-by-one.
class _LiveTypewriterText extends StatefulWidget {
  final String text;
  final TextStyle style;

  const _LiveTypewriterText({required this.text, required this.style});

  @override
  State<_LiveTypewriterText> createState() => _LiveTypewriterTextState();
}

class _LiveTypewriterTextState extends State<_LiveTypewriterText> {
  String _shown = '';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _syncTarget();
  }

  @override
  void didUpdateWidget(covariant _LiveTypewriterText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) _syncTarget();
  }

  void _syncTarget() {
    _timer?.cancel();
    if (!widget.text.startsWith(_shown)) {
      setState(() => _shown = widget.text);
      return;
    }
    _timer = Timer.periodic(const Duration(milliseconds: 18), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_shown.length >= widget.text.length) {
        timer.cancel();
        return;
      }
      setState(() {
        _shown = widget.text.substring(0, _shown.length + 1);
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Text(_shown, textAlign: TextAlign.center, style: widget.style);
  }
}

class _CinematicOrbPainter extends CustomPainter {
  final double phase;
  final double soundLevel;
  final Color accentColor;

  _CinematicOrbPainter({
    required this.phase,
    required this.soundLevel,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseR = size.width * 0.28;
    final dynamicR = baseR * (1.0 + soundLevel * 0.35 + math.sin(phase * 2 * math.pi) * 0.05);

    // Soft outer ambient wave rings
    for (int i = 0; i < 3; i++) {
      final p = (phase + i * 0.33) % 1.0;
      final r = dynamicR + p * (size.width * 0.22 + soundLevel * 22);
      final ringPaint = Paint()
        ..color = accentColor.withValues(alpha: (1 - p) * (0.28 + soundLevel * 0.25))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 + soundLevel * 2.0;
      canvas.drawCircle(center, r, ringPaint);
    }

    // Main glowing gradient orb
    final orbPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.28, -0.32),
        radius: 1.0,
        colors: [
          Colors.white.withValues(alpha: 0.92),
          accentColor,
          accentColor.withValues(alpha: 0.55),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: dynamicR));

    canvas.drawCircle(center, dynamicR, orbPaint);
  }

  @override
  bool shouldRepaint(covariant _CinematicOrbPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.soundLevel != soundLevel ||
        oldDelegate.accentColor != accentColor;
  }
}

class _GlassCircleBtn extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  const _GlassCircleBtn({
    required this.icon,
    required this.size,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: size * 0.44, color: fg),
        ),
      ),
    );
  }
}
