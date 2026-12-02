import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'dart:developer';

final sttServiceProvider = Provider<STTService>((ref) {
  return STTService();
});

class STTService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;

  Future<bool> initialize() async {
    bool available = await _speech.initialize(
      onStatus: (val) => log('onStatus: $val'),
      onError: (val) => log('onError: $val'),
    );
    return available;
  }

  void startListening(Function(String) onResult) {
    if (!_isListening) {
      _speech.listen(onResult: (val) {
        onResult(val.recognizedWords);
      });
      _isListening = true;
    }
  }

  void stopListening() {
    if (_isListening) {
      _speech.stop();
      _isListening = false;
    }
  }
}
