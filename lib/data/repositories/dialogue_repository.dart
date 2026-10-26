import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/dialogue.dart';

/// 8줄 다이얼로그 JSON을 에셋에서 한 번 로드해 캐싱.
/// R1(기초회화 상황 다이얼로그)·R2(챗 첫접촉)를 각각의 인스턴스로 제공.
class DialogueRepository {
  /// R2 챗(데이팅앱 첫접촉, 반전).
  static final DialogueRepository r2 =
      DialogueRepository._('assets/data/dialogues/vi_r2_dialogues.json');

  /// R1 기초회화(상황 중심 8줄, 기능어·종결사 학습).
  static final DialogueRepository r1 =
      DialogueRepository._('assets/data/dialogues/vi_r1_dialogues.json');

  /// 플러팅(클럽·카페·데이팅앱 첫접촉~데이트, 8줄).
  static final DialogueRepository flirt =
      DialogueRepository._('assets/data/dialogues/vi_flirt_dialogues.json');

  /// 하위호환: 기존 호출부(R2)를 위한 별칭.
  static DialogueRepository get instance => r2;

  final String _assetPath;
  DialogueRepository._(this._assetPath);

  List<Dialogue>? _cache;
  Future<List<Dialogue>>? _inflight;

  Future<List<Dialogue>> load() {
    final cached = _cache;
    if (cached != null) return Future.value(cached);
    return _inflight ??= _load();
  }

  Future<List<Dialogue>> _load() async {
    final raw = await rootBundle.loadString(_assetPath);
    final map = json.decode(raw) as Map<String, dynamic>;
    final list = ((map['dialogues'] as List<dynamic>?) ?? const [])
        .map((e) => Dialogue.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    _cache = list;
    return list;
  }
}
