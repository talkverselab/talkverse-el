import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_prefs.dart';
import 'content_sync.dart';
import '../core/embed_env.dart';

/// 단어 그림 — talkverse.uk 공용 그림 저장소(2026-11-02 개통, 일본어앱 `art_service.dart` 와 같은 구조).
///
/// - 목록 `GET https://auth.talkverse.uk/art/el/manifest` (`?level=R1..R4`)
///   → `{base, items:[{id, rank, level, word, reading, ko, en, pos, concept, jp, key_1024, key_512}]}`
/// - 그림 = `base + key`(512·1024 webp). 개념(en)이 겹치는 단어는 일본어 그림을 공유하고, 베트남 전용(음식·인물·장소)은 uk 세션이 새로 그려 같은 매니페스트에 추가.
/// - 회화 장면 컷(아직 없음): `GET …/art/el/scene/manifest?episode=<편id>` → items[{episode, cut, key_1168, key_584}] — 들어오면 [sceneCut] 이 그대로 쓴다.
/// 매니페스트는 하루 캐시. 실패해도 화면은 그림 없이 멀쩡해야 한다.
class ArtService {
  ArtService._();
  static final ArtService instance = ArtService._();

  static const manifestUrl = 'https://auth.talkverse.uk/art/el/manifest';
  static const sceneManifestUrl = 'https://auth.talkverse.uk/art/el/scene/manifest';
  static final _prefKey = pk('art_manifest_vi_v1');
  static final _prefAt = pk('art_manifest_vi_at');
  static const _ttl = Duration(hours: 24);

  String _base = '';
  final Map<String, String> _byWord = {}; // word(소문자) → key_512
  final Map<String, int> _rankByWord = {};
  final Map<String, ({String ko, String reading})> _glossByWord = {}; // 레마 칩·단어 시트용
  Future<void>? _loading;
  final Map<String, Map<int, String>> _scene = {}; // 편id → {컷 → URL}
  final Map<String, Future<void>> _sceneLoading = {};

  bool get isLoaded => _byWord.isNotEmpty;

  String _url(String key) => _base.endsWith('/') ? '$_base$key' : '$_base/$key';

  /// 단어(표제어)의 512px 그림 주소. 없으면 null.
  Future<String?> urlFor(String word) async {
    await _ensure();
    final key = _byWord[word.toLowerCase()];
    return key == null || _base.isEmpty ? null : _url(key);
  }

  /// 문장 안의 단어(띄어쓰기 단위, 구두점 제거) 중 그림이 있는 것 — 빈도 순위가 낮은(= 더 구체적인) 단어를 고른다.
  /// 예: "Cho em cà phê sữa đá nha" → cà phê(음식 그림이 들어오면) 또는 em.
  Future<MapEntry<String, String>?> urlInText(String text) async {
    await _ensure();
    if (_base.isEmpty || text.isEmpty) return null;
    final toks = text.toLowerCase().split(RegExp(r'[\s,.!?…:;"()]+')).where((t) => t.isNotEmpty).toList();
    String? best;
    int bestRank = -1;
    // 2단어 복합어(cà phê, Việt Nam…) 먼저
    for (var i = 0; i + 1 < toks.length; i++) {
      final w = '${toks[i]} ${toks[i + 1]}';
      if (_byWord.containsKey(w)) return MapEntry(w, _url(_byWord[w]!));
    }
    for (final t in toks) {
      final key = _byWord[t];
      if (key == null) continue;
      final r = _rankByWord[t] ?? 0;
      if (r > bestRank) {
        bestRank = r;
        best = t;
      }
    }
    return best == null ? null : MapEntry(best, _url(_byWord[best]!));
  }

  // 회화 레마용 번들 단어장(그림 없는 단어 포함, uk 세션 제작 2026-11-04) — 그림 DB 에 없을 때 본다
  Map<String, ({String ko, String reading})>? _conv;
  Future<Map<String, ({String ko, String reading})>> _convWords() async {
    if (_conv != null) return _conv!;
    final m = <String, ({String ko, String reading})>{};
    try {
      final j = jsonDecode(await loadAssetString('assets/data/words/el_conv_words.json')) as Map<String, dynamic>;
      for (final e in (j['entries'] as List? ?? const [])) {
        final x = e as Map<String, dynamic>;
        m[(x['word'] as String).toLowerCase()] = (ko: x['ko'] as String? ?? '', reading: x['reading'] as String? ?? '');
      }
    } catch (e) {
      debugPrint('conv words: $e');
    }
    return _conv = m;
  }

  /// 단어장 항목 — 레마 칩용. 그림 DB(그림 있음) → 번들 회화 단어장(그림 없음) 순. 없으면 null.
  Future<WordArt?> word(String base) async {
    await _ensure();
    final w = base.toLowerCase();
    final key = _byWord[w];
    final c = (await _convWords())[w];
    if (key == null) {
      return c == null ? null : WordArt(w, c.ko, c.reading, null);
    }
    // 그림 DB 는 뜻이 빈 항목이 많고 독음에 북부식이 섞여 있어 번들 값을 먼저 쓴다
    final g = _glossByWord[w];
    final ko = (g?.ko.isNotEmpty ?? false) ? g!.ko : (c?.ko ?? '');
    final reading = (c?.reading.isNotEmpty ?? false) ? c!.reading : (g?.reading ?? '');
    return WordArt(w, ko, reading, _base.isEmpty ? null : _url(key));
  }

  /// 대사 [turnNum](1부터)에 보일 컷 번호 — 대사 [total] 줄을 컷 [cuts] 장으로 고르게 나눈다(vi·fr 과 같은 규칙, 2026-12-26).
  /// 두 줄에 한 컷씩 넘기면 9줄이 넘는 편은 그림이 대사보다 앞서간다. 8줄·4컷은 두 줄에 한 컷 그대로.
  static int cutNo(int turnNum, int total, int cuts) => ((turnNum - 1) * cuts ~/ total + 1).clamp(1, cuts);

  /// [cuts](컷 번호 → 주소)에서 이 줄의 그림. 컷 수는 가장 큰 컷 번호, 빠진 컷은 가장 가까운 컷. 비었으면 null.
  static String? pickCut(Map<int, String> cuts, int turnNum, int total) {
    if (cuts.isEmpty) return null;
    final n = cutNo(turnNum, total, cuts.keys.reduce((a, b) => a > b ? a : b));
    return cuts[n] ?? cuts[cuts.keys.reduce((a, b) => (a - n).abs() <= (b - n).abs() ? a : b)];
  }

  /// 편의 장면 컷([total] = 그 편의 줄 수). 아직 el 장면 컷이 없으면 null.
  /// 학습자가 여자로 설정돼 있으면 여자판 컷(편id + '_f')을 먼저 — 없으면 기본 컷(2026-11-04).
  Future<String?> sceneCut(String episodeId, int turnNum, {required int total, bool large = false}) async {
    if (AppPrefs.isFemale) {
      final f = pickCut(await _sceneCuts('${episodeId}_f', large: large), turnNum, total);
      if (f != null) return f;
    }
    return pickCut(await _sceneCuts(episodeId, large: large), turnNum, total);
  }

  Future<Map<int, String>> _sceneCuts(String episodeId, {bool large = false}) async {
    final k = '$episodeId:${large ? 'L' : 'S'}';
    if (_scene.containsKey(k)) return _scene[k]!;
    // 시작 때 받아 둔 전체 장면 매니페스트(ContentSync) — 편마다 네트워크를 타지 않는다(2026-11-04)
    final idx = ContentSync.instance.sceneIndex[episodeId];
    if (idx != null && idx.isNotEmpty) {
      final b = ContentSync.instance.base;
      return _scene[k] = {for (final e in idx.entries) e.key: '$b/${e.value}'};
    }
    if (ContentSync.instance.sceneIndex.isNotEmpty) return _scene[k] = const {}; // 색인에 없음 = 컷 없음
    await (_sceneLoading[k] ??= () async {
      final out = <int, String>{};
      try {
        final r = await http.get(Uri.parse('$sceneManifestUrl?episode=$episodeId')).timeout(const Duration(seconds: 6));
        if (r.statusCode == 200) {
          final j = jsonDecode(r.body) as Map<String, dynamic>;
          final base = (j['base'] as String?) ?? _base;
          for (final it in (j['items'] as List? ?? const [])) {
            final m = it as Map<String, dynamic>;
            final key = (large ? m['key_1168'] : m['key_584']) as String?;
            final cut = (m['cut'] as num?)?.toInt();
            if (key != null && cut != null) out[cut] = base.endsWith('/') ? '$base$key' : '$base/$key';
          }
        }
      } catch (e) {
        debugPrint('art scene $episodeId: $e');
      }
      _scene[k] = out;
    }());
    return _scene[k] ?? const {};
  }

  Future<void> _ensure() => _loading ??= _load();

  Future<void> _load() async {
    SharedPreferences? p;
    try {
      p = await SharedPreferences.getInstance();
      final at = p.getInt(_prefAt) ?? 0;
      final cached = p.getString(_prefKey);
      if (cached != null && DateTime.now().millisecondsSinceEpoch - at < _ttl.inMilliseconds) {
        _apply(jsonDecode(cached) as Map<String, dynamic>);
        return;
      }
    } catch (_) {}
    try {
      final r = await http.get(Uri.parse(manifestUrl)).timeout(const Duration(seconds: 8));
      if (r.statusCode == 200) {
        final j = jsonDecode(r.body) as Map<String, dynamic>;
        _apply(j);
        await p?.setString(_prefKey, r.body);
        await p?.setInt(_prefAt, DateTime.now().millisecondsSinceEpoch);
        return;
      }
    } catch (e) {
      debugPrint('art manifest: $e');
    }
    // 네트워크 실패 → 오래된 캐시라도 쓴다
    try {
      final cached = p?.getString(_prefKey);
      if (cached != null) _apply(jsonDecode(cached) as Map<String, dynamic>);
    } catch (_) {}
  }

  final _byPhrase = <String, String>{};

  /// 자주 쓰는 문장 그림 주소. [id] = 문장 번호(`s13`). 없으면 null.
  Future<String?> phraseUrl(String id) async {
    await _ensure();
    final n = int.tryParse(id.replaceFirst('s', ''));
    final key = n == null ? null : _byPhrase['phrase_s${n.toString().padLeft(3, '0')}'];
    if (key == null) return null;
    return _base.endsWith('/') ? '$_base$key' : '$_base/$key';
  }

  void _apply(Map<String, dynamic> j) {
    _base = (j['base'] as String?) ?? '';
    _byWord.clear();
    _byPhrase.clear();
    _rankByWord.clear();
    _glossByWord.clear();
    for (final it in (j['items'] as List? ?? const [])) {
      final m = it as Map<String, dynamic>;
      final w = (m['word'] as String?)?.toLowerCase();
      final key = m['key_512'] as String?;
      if (w == null || key == null) continue;
      // 문장 그림(level PH, concept phrase_sNNN)은 단어 그림과 따로 둔다 — 단어 화면 개수·낱말 찾기에 섞이지 않게
      if (m['level'] == 'PH') {
        final c = m['concept'] as String?;
        if (c != null) _byPhrase[c] = key;
        continue;
      }
      _byWord[w] = key;
      _rankByWord[w] = (m['rank'] as num?)?.toInt() ?? 0;
      _glossByWord[w] = (ko: m['ko'] as String? ?? '', reading: m['reading'] as String? ?? '');
    }
  }
}

/// 그림 DB 의 단어 한 개(레마 칩·단어 시트).
class WordArt {
  final String word, ko, reading;
  final String? url;
  const WordArt(this.word, this.ko, this.reading, this.url);
}
