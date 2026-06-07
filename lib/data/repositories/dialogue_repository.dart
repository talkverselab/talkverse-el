import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/dialogue.dart';

/// R2 챗 대화 JSON을 에셋에서 한 번 로드해 캐싱.
class DialogueRepository {
  static final DialogueRepository instance = DialogueRepository._();
  DialogueRepository._();

  static const _assetPath = 'assets/data/dialogues/vi_r2_dialogues.json';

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
