import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../core/app_prefs.dart';
import '../models/dialogue.dart';
import '../../services/script_sync.dart';

/// 8줄 다이얼로그 JSON을 에셋에서 한 번 로드해 캐싱.
/// R1(기초회화 상황 다이얼로그)·R2(챗 첫접촉)를 각각의 인스턴스로 제공.
class DialogueRepository {
  /// R2 챗(언어교류앱 채팅, 반전).
  static final DialogueRepository r2 = DialogueRepository._(
    'assets/data/dialogues/el_r2_dialogues.json',
    'r2',
    '언어교류앱 채팅',
  );

  /// R1 기초회화(상황 중심 8줄, 기능어·종결사 학습).
  static final DialogueRepository r1 = DialogueRepository._(
    'assets/data/dialogues/el_r1_dialogues.json',
    'r1',
    '기초 회화',
  );

  /// 플러팅(축제·카페·언어교류앱 첫 인사~데이트, 8줄).
  static final DialogueRepository flirt = DialogueRepository._(
    'assets/data/dialogues/el_flirt_dialogues.json',
    'flirt',
    '연애 회화',
  );

  /// 새 회화(공통 원칙, 2026-11-03~) — `assets/data/dialogues/south/index.json` 이 편 파일 목록. 남부판만 있음.
  static final DialogueRepository fresh = DialogueRepository._(
    'assets/data/dialogues/south/index.json',
    'new',
    '새 회화',
  );

  static DialogueRepository? byKey(String key) =>
      switch (key) { 'r1' => r1, 'r2' => r2, 'flirt' => flirt, 'new' => fresh, _ => null };

  /// 저장소 식별 키(이어서 읽기 저장용)와 표시 이름.
  final String key;
  final String label;

  /// 하위호환: 기존 호출부(R2)를 위한 별칭.
  static DialogueRepository get instance => r2;

  /// 남부판 경로(기본). 북부판은 같은 이름에 `_north` 를 붙인 파일
  /// (예: vi_r1_dialogues_north.json) — 회화 DB 는 방언별로 따로 둔다(2026-11-02 사용자 결정).
  final String _assetPath;
  DialogueRepository._(this._assetPath, this.key, this.label);

  String get _northPath => _assetPath.replaceFirst('.json', '_north.json');

  /// 회화 원고는 서버 판이 있으면 그것(ScriptSync), 없으면 앱 안 것. [p] = `assets/data/…` 전체 경로.
  static Future<String> _read(String p) => ScriptSync.instance.load(p.replaceFirst('assets/data/', ''));

  static List<DialogueRepository> get all => [r1, r2, flirt, fresh];

  /// 서버에서 새 원고를 받았으면 읽어 둔 회화를 버린다(다음 load 때 다시 읽음).
  /// 열려 있는 목록 화면도 다시 읽게 [revision] 을 올린다(원고는 홈이 열린 뒤에 도착할 수 있다, 12-25).
  static void clearAll() {
    for (final r in all) {
      r._cache.clear();
      r._inflight.clear();
    }
    revision.value++;
  }

  static final ValueNotifier<int> revision = ValueNotifier(0);

  /// 목록 화면이 듣는 것 — 방언이 바뀌거나 새 원고가 들어옴.
  static final Listenable changes = Listenable.merge([AppPrefs.dialectNotifier, revision]);

  final Map<Dialect, List<Dialogue>> _cache = {};
  final Map<Dialect, Future<List<Dialogue>>> _inflight = {};

  /// 북부판 파일이 없어서 남부판을 대신 보여 주는 중이면 true (북부 선택 시에만 의미 있음).
  bool northMissing = false;

  /// 지금 고른 방언([AppPrefs.dialect])의 회화를 읽는다. 북부판이 없으면 남부판으로 대신한다.
  Future<List<Dialogue>> load() {
    final d = AppPrefs.dialect;
    final cached = _cache[d];
    if (cached != null) return Future.value(cached);
    return _inflight[d] ??= _load(d);
  }

  Future<List<Dialogue>> _loadIndex(Dialect d) async {
    final rev = revision.value;
    // 북부판 = assets/data/dialogues/north/index.json(같은 편 id·같은 장면 컷). 없으면 남부판으로 대신
    String raw;
    var base = 'assets/data/dialogues/south/';
    try {
      if (d == Dialect.north) {
        raw = await _read('assets/data/dialogues/north/index.json');
        base = 'assets/data/dialogues/north/';
      } else {
        raw = await _read(_assetPath);
      }
      northMissing = false;
    } catch (_) {
      raw = await _read(_assetPath);
      northMissing = d == Dialect.north;
    }
    final files = ((json.decode(raw) as Map<String, dynamic>)['episodes'] as List<dynamic>).cast<String>();
    final out = <Dialogue>[];
    for (var i = 0; i < files.length; i++) {
      final e = json.decode(await _read('$base${files[i]}')) as Map<String, dynamic>;
      final seg = files[i].split('/');
      out.add(Dialogue.fromEpisode(e, i + 1, domain: seg.length >= 3 ? seg[seg.length - 2] : ''));
    }
    if (rev == revision.value) _cache[d] = out; // 읽는 사이에 새 원고가 들어왔으면 남기지 않는다
    return out;
  }

  Future<List<Dialogue>> _load(Dialect d) async {
    if (_assetPath.endsWith('index.json')) return _loadIndex(d);
    final rev = revision.value;
    String raw;
    if (d == Dialect.north) {
      try {
        raw = await _read(_northPath);
        northMissing = false;
      } catch (_) {
        raw = await _read(_assetPath);
        northMissing = true;
      }
    } else {
      raw = await _read(_assetPath);
    }
    final map = json.decode(raw) as Map<String, dynamic>;
    final list = ((map['dialogues'] as List<dynamic>?) ?? const [])
        .map((e) => Dialogue.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    if (rev == revision.value) _cache[d] = list;
    return list;
  }
}
