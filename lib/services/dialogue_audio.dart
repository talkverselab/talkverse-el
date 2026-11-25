import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../core/app_prefs.dart';
import '../core/speech_service.dart';
import '../data/models/dialogue.dart';
import 'content_sync.dart';

/// 회화 턴의 생성 음성(mp4) — 일본어앱 `dialogue_audio.dart` 를 옮김(구조 = 일본어앱 `docs/DIALOGUE_AUDIO.md`).
/// 목록은 `ContentSync.audioIndex`(방언 → 편 → 턴 → 판 m·f). 기기에 받은 파일이 있으면 파일, 없으면 주소로 재생.
/// 음성이 없는 턴은 지금까지처럼 `SpeechService`(번들 mp3 → 기기 TTS)로 읽는다.
class DialogueAudio {
  DialogueAudio._();
  static final DialogueAudio instance = DialogueAudio._();

  AudioPlayer? _player;
  Completer<void>? _wait;
  int _gen = 0;

  /// 지금 방언·학습자 성별 판의 음성 한 줄(없으면 null).
  static AudioLine? line(String? episode, int turn) =>
      episode == null ? null : ContentSync.instance.audioIndex[AppPrefs.regionKey]?[episode]?[turn]?[AppPrefs.isFemale ? 'f' : 'm'];

  /// 녹음 문장과 지금 대사가 같은지 — 대소문자·구두점·공백은 무시, 대사의 {name} 자리는 녹음의 어떤 이름과도 맞는다.
  static bool sameText(String rec, String script) {
    String n(String s) => s.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '');
    final parts = script.split('{name}').map(n).toList();
    final r = n(rec);
    if (parts.length == 1) return r == parts[0];
    if (!r.startsWith(parts.first) || !r.endsWith(parts.last)) return false;
    var at = parts.first.length;
    for (final p in parts.sublist(1, parts.length - 1)) {
      final i = r.indexOf(p, at);
      if (i < 0) return false;
      at = i + p.length;
    }
    return at <= r.length - parts.last.length;
  }

  /// 자주 쓰는 문장(서버 음성 목록의 편 id 가 `l0_` 로 시작) — 글자로 찾는다. 지금 방언·학습자 성별 판.
  /// 서버에 음성을 올리면 앱이 목록을 받아 저절로 쓴다(새 빌드 없이).
  static Object? _phraseSrc;
  static Map<String, (String, int)> _phrase = const {};
  static String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '');
  static (String, int)? phrase(String vi) {
    final idx = ContentSync.instance.audioIndex[AppPrefs.regionKey];
    if (idx == null) return null;
    if (!identical(idx, _phraseSrc)) {
      _phraseSrc = idx;
      final g = AppPrefs.isFemale ? 'f' : 'm';
      _phrase = {
        for (final e in idx.entries)
          if (e.key.startsWith('l0_'))
            for (final t in e.value.entries)
              if (t.value[g] != null) _norm(t.value[g]!.text): (e.key, t.key),
      };
    }
    return _phrase[_norm(vi)];
  }

  /// 음성을 끝까지 재생한다. 음성이 없거나 재생에 실패하면 false(부르는 쪽이 기존 음성으로 넘긴다).
  Future<bool> play(String? episode, int turn, {double rate = 1.0}) async {
    final l = line(episode, turn);
    if (l == null) return false;
    final my = ++_gen;
    try {
      await SpeechService.instance.stop();
      final p = _player ??= AudioPlayer();
      await p.stop();
      final old = _wait;
      if (old != null && !old.isCompleted) old.complete();
      final done = _wait = Completer<void>();
      final sub = p.onPlayerComplete.listen((_) {
        if (!done.isCompleted) done.complete();
      });
      try {
        final url = '${ContentSync.instance.base}/${l.key}';
        final f = ContentSync.instance.localFile(url);
        await p.setPlaybackRate(rate);
        await p.play(f != null ? DeviceFileSource(f.path) : UrlSource(url)).timeout(const Duration(seconds: 12));
        if (my != _gen) return true;
        await p.setPlaybackRate(rate); // 일부 기기는 재생을 시작한 뒤에야 속도가 먹는다
        await done.future.timeout(Duration(milliseconds: (l.ms / rate).round() + 6000), onTimeout: () {});
      } finally {
        await sub.cancel();
      }
      return true;
    } catch (e) {
      debugPrint('DialogueAudio: 재생 실패 $episode/$turn $e');
      return false;
    }
  }

  Future<void> stop() async {
    _gen++;
    final w = _wait;
    if (w != null && !w.isCompleted) w.complete();
    try {
      await _player?.stop();
    } catch (_) {}
    await SpeechService.instance.stop();
  }
}

/// 대사 한 줄 읽기: 생성 음성이 있으면 그것, 없으면 기존 음성. 끝날 때까지 기다린다.
Future<void> speakLine(DialogueLine l, {double rate = 1.0}) async {
  if (l.audio != null && await DialogueAudio.instance.play(l.ep, l.num, rate: rate)) return; // 녹음이 지금 대사와 다르면 기기 TTS
  await SpeechService.instance.speakAndWait(l.viText, gender: l.maleVoice ? Gender.male : Gender.female, rate: rate);
}

/// 낱말·짧은 문장 듣기 — 서버에 그 글의 음성이 있으면 그것, 없으면 앱 안 음성·기기 음성([SpeechService]).
Future<void> speakPhrase(String vi) async {
  final hit = DialogueAudio.phrase(vi);
  if (hit != null && await DialogueAudio.instance.play(hit.$1, hit.$2)) return;
  await SpeechService.instance.speak(vi);
}
