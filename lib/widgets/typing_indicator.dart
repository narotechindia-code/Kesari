import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Soothing waving status phrases ("Brewing thoughts…", "Weaving words…", etc.)
/// shown while the assistant prepares a response.
class TypingIndicator extends StatefulWidget {
  final String thinkingMode;

  const TypingIndicator({
    super.key,
    required this.thinkingMode,
  });

  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveCtrl;
  Timer? _phraseTimer;
  int _phraseIdx = 0;

  static const List<String> _phrases = [
    'Brewing thoughts…',
    'Weaving words…',
    'Gathering insights…',
    'Soothing ideas…',
    'Crafting reply…',
    'Listening closely…',
    'Reflecting…',
  ];

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();

    _phraseTimer = Timer.periodic(const Duration(milliseconds: 2300), (_) {
      if (mounted) {
        setState(() => _phraseIdx = (_phraseIdx + 1) % _phrases.length);
      }
    });
  }

  @override
  void dispose() {
    _phraseTimer?.cancel();
    _waveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.secondary;
    final phrase = _phrases[_phraseIdx];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _waveCtrl,
            builder: (_, __) {
              final pulse = 0.78 + math.sin(_waveCtrl.value * 2 * math.pi) * 0.22;
              return Transform.scale(
                scale: pulse,
                child: Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.45),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: AnimatedBuilder(
              key: ValueKey(_phraseIdx),
              animation: _waveCtrl,
              builder: (_, __) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(phrase.length, (i) {
                    final wave = math.sin(
                      _waveCtrl.value * 2 * math.pi - i * 0.35,
                    );
                    final dy = wave * -2.2;
                    final alpha = (0.55 + (wave + 1) * 0.225).clamp(0.45, 1.0);
                    return Transform.translate(
                      offset: Offset(0, dy),
                      child: Text(
                        phrase[i],
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: theme.colorScheme.onSurface.withValues(alpha: alpha),
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
