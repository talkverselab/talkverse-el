import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/alphabet.dart';

/// 알파벳 JSON을 에셋에서 한 번 로드해 캐싱.
class AlphabetRepository {
  static final AlphabetRepository instance = AlphabetRepository._();
  AlphabetRepository._();

  static const _assetPath = 'assets/data/alphabet/vi_alphabet.json';

  AlphabetData? _cache;
  Future<AlphabetData>? _inflight;

  Future<AlphabetData> load() {
    final cached = _cache;
    if (cached != null) return Future.value(cached);
    return _inflight ??= _load();
  }

  Future<AlphabetData> _load() async {
    final raw = await rootBundle.loadString(_assetPath);
    final map = json.decode(raw) as Map<String, dynamic>;

    final letters = (map['letters'] as List<dynamic>)
        .map((e) => AlphabetLetter.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    final tones = (map['tones'] as List<dynamic>)
        .map((e) => ToneMark.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);

    final data = AlphabetData(letters: letters, tones: tones);
    _cache = data;
    return data;
  }

  /// 알파벳·발음 메뉴 데이터: (묶음 [(id, 이름)], 칸 목록).
  Future<(List<(String, String)>, List<SoundUnit>)>? _sounds;
  Future<(List<(String, String)>, List<SoundUnit>)> sounds() => _sounds ??= () async {
        final m = json.decode(await rootBundle.loadString('assets/data/alphabet/vi_sounds.json')) as Map<String, dynamic>;
        final groups = [for (final g in (m['meta']['groups'] as List)) ((g as Map)['id'] as String, g['label'] as String)];
        final units = [for (final u in (m['units'] as List)) SoundUnit.fromJson(u as Map<String, dynamic>)];
        return (groups, units);
      }();
}
