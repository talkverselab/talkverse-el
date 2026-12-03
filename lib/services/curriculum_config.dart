import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/embed_env.dart';

/// 토크버스 커리큘럼 단계 목록 — CURRICULUM_SPEC §12(2026-11-23 사용자 「내용도 모두 DB에서 · 5단계까지」).
/// 기본값 = 앱 안 `assets/data/curriculum_el.json`, 시작 때 서버 `talkverse.uk/api/curriculum/el` 의 rev 가 더 크면 그것(기기에 보관).
/// 형식 {rev, stages:[{n,title,desc,dialogueIds,pick,pass,daily}], prep:[]}. 편이 0개인 단계는 숨김. 읽기에 실패하면 [stages] 가 비어 옛 동작(회화 레벨).
class CurStage {
  final int n;
  final String title, desc;
  final List<String> dialogueIds;
  final List<int> pick;
  final int pass;
  final bool free; // 이용권 없이 열림(서버 값, 없으면 1단계만)
  const CurStage(this.n, this.title, this.desc, this.dialogueIds, this.pick, this.pass, {bool? free}) : free = free ?? n == 1;

  static CurStage? fromJson(Map<String, dynamic> j) {
    final n = (j['n'] as num?)?.toInt();
    if (n == null) return null;
    final pick = [for (final x in (j['pick'] as List? ?? const [3, 5, 10])) if (x is num) x.toInt()];
    return CurStage(
      n,
      j['title'] as String? ?? '$n단계',
      j['desc'] as String? ?? '',
      [for (final x in (j['dialogueIds'] as List? ?? const [])) '$x'],
      pick.isEmpty ? const [3, 5, 10] : pick,
      (j['pass'] as num?)?.toInt() ?? 80,
      free: j['free'] as bool?,
    );
  }
}

class CurriculumConfig {
  CurriculumConfig._();
  static final CurriculumConfig instance = CurriculumConfig._();
  static const url = 'https://talkverse.uk/api/curriculum/el';
  static const asset = 'assets/data/curriculum_el.json';
  static String get _cacheKey => pk('curriculum_cfg_v1');

  int rev = 0;
  List<CurStage> stages = const [];
  int freeSenseLevels = 1; // 언어감각 무료 급 수(서버 값)
  int freeSteps = 2; // 문법 스텝 무료 한도(베트남어는 문법 스텝 메뉴가 없어 아직 안 씀)
  Future<void>? _loading;

  Future<void> ensureLoaded() => _loading ??= _load();

  /// JSON 한 벌을 읽어 단계 목록으로(편이 없는 단계는 뺌). 형식이 틀리면 null.
  @visibleForTesting
  static (int, List<CurStage>, int, int)? parseAll(String raw) {
    final p = parse(raw);
    if (p == null) return null;
    final j = json.decode(raw) as Map<String, dynamic>;
    return (p.$1, p.$2, (j['freeSenseLevels'] as num?)?.toInt() ?? 1, (j['freeSteps'] as num?)?.toInt() ?? 2);
  }

  static (int, List<CurStage>)? parse(String raw) {
    try {
      final j = json.decode(raw) as Map<String, dynamic>;
      final st = [for (final s in (j['stages'] as List? ?? const [])) if (s is Map<String, dynamic>) CurStage.fromJson(s)]
          .whereType<CurStage>()
          .where((s) => s.dialogueIds.isNotEmpty)
          .toList()
        ..sort((a, b) => a.n.compareTo(b.n));
      return ((j['rev'] as num?)?.toInt() ?? 0, st);
    } catch (_) {
      return null;
    }
  }

  void _use((int, List<CurStage>, int, int)? p) {
    if (p == null) return;
    rev = p.$1;
    stages = p.$2;
    freeSenseLevels = p.$3;
    freeSteps = p.$4;
  }

  Future<void> _load() async {
    try {
      _use(parseAll(await loadAssetString(asset)));
    } catch (_) {}
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      final cached = parseAll(prefs.getString(_cacheKey) ?? '');
      if (cached != null && cached.$1 > rev) _use(cached);
    } catch (_) {}
    // 서버(배포 전에는 404) — 기다리지 않고 받아 두면 다음에 연 화면부터 쓴다
    () async {
      try {
        final r = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 6));
        if (r.statusCode != 200) return;
        final body = utf8.decode(r.bodyBytes);
        final p = parseAll(body);
        if (p == null || p.$1 <= rev) return;
        _use(p);
        await prefs?.setString(_cacheKey, body);
      } catch (_) {}
    }();
  }
}
