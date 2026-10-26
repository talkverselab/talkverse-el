import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/scene_card.dart';

/// 카페·펍·클럽 회화 카드 JSON을 한 번 로드해 캐싱.
class SceneCardRepository {
  static final SceneCardRepository instance = SceneCardRepository._();
  SceneCardRepository._();

  static const _assetPath = 'assets/data/sentences/vi_scene_cards.json';

  SceneDeck? _cache;
  Future<SceneDeck>? _inflight;

  Future<SceneDeck> load() {
    final cached = _cache;
    if (cached != null) return Future.value(cached);
    return _inflight ??= _load();
  }

  Future<SceneDeck> _load() async {
    final raw = await rootBundle.loadString(_assetPath);
    final map = json.decode(raw) as Map<String, dynamic>;
    final cats = ((map['cats'] as List<dynamic>?) ?? const [])
        .map((e) => SceneCat.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    final cards = ((map['cards'] as List<dynamic>?) ?? const [])
        .map((e) => SceneCard.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    final deck = SceneDeck(cats: cats, cards: cards);
    _cache = deck;
    return deck;
  }
}
