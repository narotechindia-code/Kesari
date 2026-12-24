import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/speech_service.dart';

final speechServiceProvider = Provider<SpeechService>((ref) {
  return SpeechService();
});

class SpeechState {
  final bool isListening;
  final String recognizedText;
  final double soundLevel;

  const SpeechState({
    this.isListening = false,
    this.recognizedText = '',
    this.soundLevel = 0.0,
  });

  SpeechState copyWith({
    bool? isListening,
    String? recognizedText,
    double? soundLevel,
  }) {
    return SpeechState(
      isListening: isListening ?? this.isListening,
      recognizedText: recognizedText ?? this.recognizedText,
      soundLevel: soundLevel ?? this.soundLevel,
    );
  }
}

class SpeechNotifier extends StateNotifier<SpeechState> {
  final SpeechService _service;

  SpeechNotifier(this._service) : super(const SpeechState());

  Future<void> startListening({Function(String text)? onResult}) async {
    state = state.copyWith(isListening: true, recognizedText: '', soundLevel: 0.0);
    final started = await _service.startListening(
      onResult: (text) {
        state = state.copyWith(recognizedText: text);
        onResult?.call(text);
      },
      onSoundLevel: (level) {
        state = state.copyWith(soundLevel: level);
      },
      onDone: () {
        state = state.copyWith(isListening: false, soundLevel: 0.0);
      },
    );
    if (!started) {
      state = state.copyWith(isListening: false, soundLevel: 0.0);
    }
  }

  Future<void> toggleListening(Function(String text) onResult) async {
    if (state.isListening) {
      await stop();
    } else {
      await startListening(onResult: onResult);
    }
  }

  Future<void> stop() async {
    await _service.stopListening();
    state = state.copyWith(isListening: false, soundLevel: 0.0);
  }
}

final speechNotifierProvider =
    StateNotifierProvider<SpeechNotifier, SpeechState>((ref) {
  final service = ref.watch(speechServiceProvider);
  return SpeechNotifier(service);
});
