import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class SpeechService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isAvailable = false;
  VoidCallback? _onDone;

  bool get isAvailable => _isAvailable;
  bool get isListening => _speech.isListening;

  Future<bool> initialize() async {
    final status = await Permission.microphone.request();
    if (!status.isGranted) return false;

    _isAvailable = await _speech.initialize(
      onError: (val) {
        debugPrint('Speech Error: ${val.errorMsg}');
        _notifyDone();
      },
      onStatus: (val) {
        debugPrint('Speech Status: $val');
        if (val == 'done' || val == 'notListening') {
          _notifyDone();
        }
      },
    );
    return _isAvailable;
  }

  void _notifyDone() {
    final cb = _onDone;
    _onDone = null;
    cb?.call();
  }

  Future<bool> startListening({
    required Function(String text) onResult,
    required VoidCallback onDone,
    Function(double level)? onSoundLevel,
  }) async {
    _onDone = onDone;

    if (!_isAvailable) {
      final initialized = await initialize();
      if (!initialized) {
        _notifyDone();
        return false;
      }
    }

    await _speech.listen(
      onResult: (val) {
        onResult(val.recognizedWords);
        if (val.finalResult) {
          _notifyDone();
        }
      },
      onSoundLevelChange: (level) {
        // Normalize typical -2..10 dB range into 0.0..1.0
        final normalized = ((level + 2.0) / 12.0).clamp(0.0, 1.0);
        onSoundLevel?.call(normalized);
      },
      listenOptions: stt.SpeechListenOptions(
        partialResults: true,
        cancelOnError: true,
        onDevice: false,
        listenFor: const Duration(seconds: 45),
        pauseFor: const Duration(seconds: 5),
      ),
    );
    return true;
  }

  Future<void> stopListening() async {
    _onDone = null;
    if (_speech.isListening) {
      await _speech.stop();
    }
  }
}
