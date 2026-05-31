/// 기능어 한 개.
class FunctionWord {
  final String w;
  final String ko;
  final String ex; // 예문(선택)
  const FunctionWord({required this.w, required this.ko, this.ex = ''});

  factory FunctionWord.fromJson(Map<String, dynamic> j) => FunctionWord(
        w: j['w'] as String? ?? '',
        ko: j['ko'] as String? ?? '',
        ex: j['ex'] as String? ?? '',
      );
}

/// 기능어 부류 (부정·의문사·시제 …).
class FunctionGroup {
  final String key;
  final String title;
  final String emoji;
  final List<FunctionWord> words;
  const FunctionGroup({
    required this.key,
    required this.title,
    required this.emoji,
    required this.words,
  });

  factory FunctionGroup.fromJson(Map<String, dynamic> j) => FunctionGroup(
        key: j['key'] as String? ?? '',
        title: j['title'] as String? ?? '',
        emoji: j['emoji'] as String? ?? '',
        words: (j['words'] as List<dynamic>? ?? const [])
            .map((e) => FunctionWord.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
      );
}
