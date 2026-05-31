import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/function_word.dart';

/// 기능어 JSON을 에셋에서 한 번 로드해 캐싱.
class FunctionWordRepository {
  static final FunctionWordRepository instance = FunctionWordRepository._();
  FunctionWordRepository._();

  static const _assetPath = 'assets/data/functionwords/vi_functionwords.json';

  List<FunctionGroup>? _cache;
  Future<List<FunctionGroup>>? _inflight;

  Future<List<FunctionGroup>> load() {
    final cached = _cache;
    if (cached != null) return Future.value(cached);
    return _inflight ??= _load();
  }

  Future<List<FunctionGroup>> _load() async {
    final raw = await rootBundle.loadString(_assetPath);
    final map = json.decode(raw) as Map<String, dynamic>;
    final list = (map['groups'] as List<dynamic>)
        .map((e) => FunctionGroup.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    _cache = list;
    return list;
  }
}
