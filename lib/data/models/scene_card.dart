/// 카페·펍·클럽 회화 플래시카드 한 장.
class SceneCard {
  final String vi;
  final String ko;
  final String read; // 한글 독음
  final String cat; // 카테고리 key
  final String focus; // 문법·핵심단어 포인트

  const SceneCard({
    required this.vi,
    required this.ko,
    required this.read,
    required this.cat,
    required this.focus,
  });

  factory SceneCard.fromJson(Map<String, dynamic> j) => SceneCard(
        vi: j['vi'] as String? ?? '',
        ko: j['ko'] as String? ?? '',
        read: j['read'] as String? ?? '',
        cat: j['cat'] as String? ?? '',
        focus: j['focus'] as String? ?? '',
      );
}

/// 카테고리 메타 (칩 라벨·이모지).
class SceneCat {
  final String key;
  final String label;
  final String emoji;
  const SceneCat({required this.key, required this.label, required this.emoji});

  factory SceneCat.fromJson(Map<String, dynamic> j) => SceneCat(
        key: j['key'] as String? ?? '',
        label: j['label'] as String? ?? '',
        emoji: j['emoji'] as String? ?? '',
      );
}

/// 덱 전체(카테고리 + 카드).
class SceneDeck {
  final List<SceneCat> cats;
  final List<SceneCard> cards;
  const SceneDeck({required this.cats, required this.cards});
}
