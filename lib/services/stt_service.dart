import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// speech_to_text 래퍼(음성 인식) — 한국어앱에서 옮김(2026-12-02). 인식 언어는 베트남어(vi-VN). 읽어 주는 쪽은 core/speech_service.dart.
/// [listen] 은 마이크가 실제로 열린 뒤 끝나므로, 끝난 직후 타이머를 시작하면 「시작하자마자 녹음」이 된다.
class SttService {
  SttService._();
  static final SttService instance = SttService._();

  final SpeechToText _stt = SpeechToText();
  bool? _available;
  String _localeId = 'vi_VN';
  String? _lastError;

  String? get lastError => _lastError;

  /// 1회 초기화(마이크 권한 요청 포함). 실패하면 false.
  Future<bool> init() async {
    if (_available != null) return _available!;
    try {
      final ok = await _stt.initialize(
        onError: (SpeechRecognitionError e) => _lastError = e.errorMsg,
        finalTimeout: const Duration(milliseconds: 800),
      );
      _available = ok;
      if (ok) await _pickLocale();
    } catch (_) {
      _available = false;
    }
    return _available!;
  }

  Future<void> _pickLocale() async {
    try {
      final locales = await _stt.locales();
      for (final p in ['vi_VN', 'vi-VN']) {
        if (locales.any((l) => l.localeId == p)) {
          _localeId = p;
          return;
        }
      }
      final any = locales.where((l) => l.localeId.toLowerCase().startsWith('vi'));
      if (any.isNotEmpty) _localeId = any.first.localeId;
    } catch (_) {}
  }

  /// 녹음 시작. [maxFor] 동안 듣고 부분 결과마다 [onResult].
  Future<bool> listen({required void Function(String words, bool isFinal) onResult, required Duration maxFor}) async {
    if (!(await init())) return false;
    _lastError = null;
    if (_stt.isListening) await _stt.cancel();
    try {
      await _stt.listen(
        onResult: (SpeechRecognitionResult r) => onResult(r.recognizedWords, r.finalResult),
        listenOptions: SpeechListenOptions(
          localeId: _localeId,
          partialResults: true,
          listenMode: ListenMode.dictation,
          cancelOnError: true,
          listenFor: maxFor,
          pauseFor: maxFor,
          autoPunctuation: false,
          enableHapticFeedback: false,
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> stop() async {
    if (_stt.isListening) await _stt.stop();
  }

  Future<void> cancel() async {
    if (_stt.isListening) await _stt.cancel();
  }
}
