import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/sentence.dart';

/// R1 회화 문장 JSON을 에셋에서 한 번 로드해 캐싱.
class SentenceRepository {
  static final SentenceRepository instance = SentenceRepository._();
  SentenceRepository._();

  static const _assetPath = 'assets/data/sentences/vi_r1_sentences.json';

  List<Sentence>? _cache;
  Future<List<Sentence>>? _inflight;

  Future<List<Sentence>> load() {
    final cached = _cache;
    if (cached != null) return Future.value(cached);
    return _inflight ??= _load();
  }

  Future<List<Sentence>> _load() async {
    final raw = await rootBundle.loadString(_assetPath);
    final map = json.decode(raw) as Map<String, dynamic>;
    final list = (map['sentences'] as List<dynamic>)
        .map((e) => Sentence.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    _cache = list;
    return list;
  }

  /// 단계별 필터 (1=기능어만, 2=종결사).
  Future<List<Sentence>> byStage(int stage) async {
    final all = await load();
    return all.where((s) => s.stage == stage).toList(growable: false);
  }
}
