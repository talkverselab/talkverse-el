import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_tts/flutter_tts.dart';

/// 발음 재생 서비스.
///
/// 파일명은 **베트남어 원어**에서 결정론적으로 만든다(인덱스/순서 무관).
/// → 문장 정렬이 바뀌어도 같은 베트남어면 같은 mp3를 가리킨다.
///   예: "Mày biết gì không?" → assets/audio/Mày_biết_gì_không.mp3
///
/// vbee.ai 합성 mp3가 있으면 그걸 재생, 없으면 기기 내장 TTS(vi-VN)로 폴백.
class SpeechService {
  SpeechService._();
  static final SpeechService instance = SpeechService._();

  final AudioPlayer _player = AudioPlayer();
  final FlutterTts _tts = FlutterTts();
  bool _ttsReady = false;

  /// 베트남어 원어 → 파일명 슬러그(베트남어 글자·성조 유지, 구두점 제거, 공백→_).
  /// Python 생성 스크립트(tool/audio_filenames.py)와 동일 규칙이어야 한다.
  static String slug(String vi) {
    var s = vi.trim();
    // 파일명 불가 문자 + 일반 구두점 제거(… 포함)
    s = s.replaceAll(RegExp(r'''[\\/?!.,;:"*<>|…“”'`()\[\]{}]'''), '');
    s = s.replaceAll(RegExp(r'\s+'), '_');
    return s;
  }

  /// assets/audio/ 루트 기준 상대 경로(audioplayers AssetSource용).
  static String _audioPath(String vi) => 'audio/${slug(vi)}.mp3';

  Future<void> _initTts() async {
    if (_ttsReady) return;
    await _tts.setLanguage('vi-VN');
    await _tts.setSpeechRate(0.45);
    await _tts.setPitch(1.0);
    _ttsReady = true;
  }

  Future<bool> _hasAsset(String fullPath) async {
    try {
      await rootBundle.load(fullPath);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// 베트남어 문장을 재생. vbee mp3 우선, 없으면 기기 TTS.
  Future<void> speak(String vi) async {
    final rel = _audioPath(vi);
    final has = await _hasAsset('assets/$rel');
    if (has) {
      await _player.stop();
      await _player.play(AssetSource(rel));
      return;
    }
    await _initTts();
    await _tts.stop();
    await _tts.speak(vi);
  }

  Future<void> stop() async {
    await _player.stop();
    if (_ttsReady) await _tts.stop();
  }
}
