import 'dart:convert';


import '../models/scene_card.dart';
import '../../core/embed_env.dart';

/// 카페·펍·클럽 회화 카드 JSON을 한 번 로드해 캐싱.
class SceneCardRepository {
  static final SceneCardRepository instance = SceneCardRepository._();
  SceneCardRepository._();

  static const _assetPath = 'assets/data/sentences/el_scene_cards.json';
  static const hidden = {'pub', 'club'};

  SceneDeck? _cache;
  Future<SceneDeck>? _inflight;

  Future<SceneDeck> load() {
    final cached = _cache;
    if (cached != null) return Future.value(cached);
    return _inflight ??= _load();
  }

  Future<SceneDeck> _load() async {
    final raw = await loadAssetString(_assetPath);
    final map = json.decode(raw) as Map<String, dynamic>;
    final cats = ((map['cats'] as List<dynamic>?) ?? const [])
        .map((e) => SceneCat.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    final cards = ((map['cards'] as List<dynamic>?) ?? const [])
        .map((e) => SceneCard.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    // 12세 이용가: 술자리·클럽 묶음(pub·club)은 문장을 바꿀 때까지 앱에서 감춘다(사용자 2026-11-25 「12세버전으로」 — 자료는 그대로 둠)
    final deck = SceneDeck(cats: cats.where((c) => !hidden.contains(c.key)).toList(growable: false), cards: cards.where((c) => !hidden.contains(c.cat)).toList(growable: false));
    _cache = deck;
    return deck;
  }
}
