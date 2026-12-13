import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'app_prefs.dart';
import '../core/embed_env.dart';

/// 화자 성별 — 오디오는 남/여 따로 보관. R1은 모두 여성.
enum Gender { female, male }

/// 발음 재생 서비스.
///
/// 파일명은 **베트남어 원어**에서 결정론적으로 만든다(인덱스/순서 무관).
/// 경로는 **지역/성별**로 분리: `assets/audio/{south|north}/{female|male}/{slug}.mp3`
///   예: 남부 여성 "Mày biết gì không?" → assets/audio/south/female/Mày_biết_gì_không.mp3
///
/// 조회 순서: 현지역·요청성별 → 현지역·여성 → 북부·여성(edge-tts 기본) → 기기 TTS(vi-VN).
/// → vbee 남부 mp3를 south/female 에 넣으면 남부 사용자에게 자동 적용.
class SpeechService {
  SpeechService._();
  static final SpeechService instance = SpeechService._();

  final AudioPlayer _player = AudioPlayer()..audioCache = AudioCache(prefix: audioPrefix);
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

  /// 기기에 그리스어 음성이 있는지(외부 리뷰 12-13 — 없으면 「글자와 발음」에서 알린다). 알 수 없으면 있다고 본다.
  Future<bool> hasGreekVoice() async {
    try {
      final ok = await _tts.isLanguageAvailable('el-GR');
      return ok == true || ok == 1;
    } catch (_) {
      return true;
    }
  }

  Future<void> _initTts() async {
    if (_ttsReady) return;
    await _tts.setLanguage('el-GR');
    await _tts.setSpeechRate(0.45);
    await _tts.setPitch(1.0);
    _ttsReady = true;
  }

  Future<bool> _hasAsset(String fullPath) async {
    try {
      await loadAssetBytes(fullPath);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// 베트남어 문장을 재생. 지역/성별 mp3 우선, 없으면 기기 TTS.
  Future<void> speak(String vi, {Gender gender = Gender.female}) async {
    final sl = slug(vi);
    final region = AppPrefs.regionKey; // 'south' | 'north'
    final g = gender == Gender.male ? 'male' : 'female';
    // 우선순위: 현지역·요청성별 → 현지역·여성 → 북부·여성(기본) → 기기 TTS.
    final candidates = <String>{
      'audio/$region/$g/$sl.mp3',
      'audio/$region/female/$sl.mp3',
      'audio/north/female/$sl.mp3',
    };
    for (final rel in candidates) {
      if (await _hasAsset('assets/$rel')) {
        await _player.stop();
        await _player.play(AssetSource(rel));
        return;
      }
    }
    await _initTts();
    await _tts.stop();
    await _tts.speak(vi);
  }

  /// 문장을 재생하고 **끝날 때까지** 기다린다(순차 재생용). [rate] 1.0 = 보통.
  /// mp3 는 onPlayerComplete, 기기 TTS 는 awaitSpeakCompletion 으로 끝을 안다. 20초 넘으면 포기.
  Future<void> speakAndWait(String vi,
      {Gender gender = Gender.female, double rate = 1.0}) async {
    final sl = slug(vi);
    final region = AppPrefs.regionKey;
    final g = gender == Gender.male ? 'male' : 'female';
    final candidates = <String>{
      'audio/$region/$g/$sl.mp3',
      'audio/$region/female/$sl.mp3',
      'audio/north/female/$sl.mp3',
    };
    for (final rel in candidates) {
      if (await _hasAsset('assets/$rel')) {
        await _player.stop();
        final done = _player.onPlayerComplete.first.then((_) {}, onError: (_) {});
        await _player.setPlaybackRate(rate);
        await _player.play(AssetSource(rel));
        await done.timeout(const Duration(seconds: 20), onTimeout: () {});
        return;
      }
    }
    await _initTts();
    await _tts.stop();
    await _tts.setSpeechRate(0.45 * rate);
    await _tts.awaitSpeakCompletion(true);
    await _tts.speak(vi).timeout(const Duration(seconds: 20), onTimeout: () => 0);
    await _tts.setSpeechRate(0.45);
    await _tts.awaitSpeakCompletion(false);
  }

  Future<void> stop() async {
    await _player.stop();
    if (_ttsReady) await _tts.stop();
  }
}
