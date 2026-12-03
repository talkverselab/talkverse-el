import 'dart:convert';


import '../models/alphabet.dart';
import '../../core/embed_env.dart';

/// 알파벳 JSON을 에셋에서 한 번 로드해 캐싱.
class AlphabetRepository {
  static final AlphabetRepository instance = AlphabetRepository._();
  AlphabetRepository._();

  static const _assetPath = 'assets/data/alphabet/el_alphabet.json';

  AlphabetData? _cache;
  Future<AlphabetData>? _inflight;

  Future<AlphabetData> load() {
    final cached = _cache;
    if (cached != null) return Future.value(cached);
    return _inflight ??= _load();
  }

  Future<AlphabetData> _load() async {
    final raw = await loadAssetString(_assetPath);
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
  /// 가르치는 차례 (번호, 이름, 한 줄 안내) — sounds() 뒤에 채워진다.
  List<(int, String, String)> steps = const [];
  Future<(List<(String, String)>, List<SoundUnit>)>? _sounds;
  Future<(List<(String, String)>, List<SoundUnit>)> sounds() => _sounds ??= () async {
        final m = json.decode(await loadAssetString('assets/data/alphabet/el_sounds.json')) as Map<String, dynamic>;
        steps = [for (final g in ((m['meta']['steps'] as List?) ?? const [])) ((g as Map)['id'] as int, g['label'] as String, g['lead'] as String)];
        final groups = [for (final g in (m['meta']['groups'] as List)) ((g as Map)['id'] as String, g['label'] as String)];
        final units = [for (final u in (m['units'] as List)) SoundUnit.fromJson(u as Map<String, dynamic>)];
        return (groups, units);
      }();
}
