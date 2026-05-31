import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/particle.dart';

/// 어감종결사 JSON을 에셋에서 한 번 로드해 캐싱.
class ParticleRepository {
  static final ParticleRepository instance = ParticleRepository._();
  ParticleRepository._();

  static const _assetPath = 'assets/data/particles/vi_particles.json';

  List<Particle>? _cache;
  Future<List<Particle>>? _inflight;

  Future<List<Particle>> load() {
    final cached = _cache;
    if (cached != null) return Future.value(cached);
    return _inflight ??= _load();
  }

  Future<List<Particle>> _load() async {
    final raw = await rootBundle.loadString(_assetPath);
    final map = json.decode(raw) as Map<String, dynamic>;
    final list = (map['particles'] as List<dynamic>)
        .map((e) => Particle.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    _cache = list;
    return list;
  }
}
