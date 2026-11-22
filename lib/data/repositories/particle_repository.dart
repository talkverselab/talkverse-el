import 'dart:convert';


import '../models/particle.dart';
import '../../services/script_sync.dart';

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
    final raw = await ScriptSync.instance.load(_assetPath.substring('assets/data/'.length)); // 서버 원고가 있으면 그것(문법 내용은 심사 없이 갱신)
    final map = json.decode(raw) as Map<String, dynamic>;
    final list = (map['particles'] as List<dynamic>)
        .map((e) => Particle.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    _cache = list;
    return list;
  }
}
