/// 말하기 판정(그리스어, 외부 리뷰 12-13 — 베트남어용에서 바꿈) — **낱말 단위**로 견준다.
/// 강세 부호(ά/α)·분음 부호(ϊ/ι)·끝 시그마(ς/σ)·대소문자·문장부호(그리스어 물음표 ; ·, 윗점 ·, « »)는 무시하고,
/// 숫자는 인식기가 「3」/「τρία」로 달리 내므로 숫자 토막은 뺀다.
/// 목표 낱말 중 순서대로 맞힌 비율 ≥ 0.8 이면 통과, 3낱말 이하는 전부 맞아야 통과.
class SpeakMatch {
  SpeakMatch._();

  static const double threshold = 0.8;

  /// 부호 붙은 그리스어 글자 → 맨 글자(합성형). 분리형 부호(U+0301·U+0308·U+0344)는 따로 지운다.
  static const _fold = {
    'ά': 'α', 'έ': 'ε', 'ή': 'η', 'ί': 'ι', 'ό': 'ο', 'ύ': 'υ', 'ώ': 'ω',
    'ϊ': 'ι', 'ϋ': 'υ', 'ΐ': 'ι', 'ΰ': 'υ', 'ς': 'σ',
    'ὰ': 'α', 'ὲ': 'ε', 'ὴ': 'η', 'ὶ': 'ι', 'ὸ': 'ο', 'ὺ': 'υ', 'ὼ': 'ω',
  };

  static String _plain(String s) {
    final b = StringBuffer();
    for (final c in s.toLowerCase().replaceAll(RegExp('[\u0300\u0301\u0308\u0344\u0342]'), '').split('')) {
      b.write(_fold[c] ?? c);
    }
    return b.toString();
  }

  static List<String> words(String s) => _plain(s)
      .replaceAll(RegExp(r'''[.,!?;:…“”"'`()\[\]{}\-–—~«»\u037E\u0387·]'''), ' ')
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty && !RegExp(r'\d').hasMatch(w))
      .toList();

  static double score(String target, String heard) {
    final a = words(target), b = words(heard);
    if (a.isEmpty || b.isEmpty) return 0;
    return _lcs(a, b) / a.length;
  }

  static bool pass(String target, String heard) {
    final n = words(target).length;
    final s = score(target, heard);
    return n <= 3 ? s >= 0.999 : s >= threshold;
  }

  static int _lcs(List<String> a, List<String> b) {
    var prev = List<int>.filled(b.length + 1, 0);
    for (var i = 1; i <= a.length; i++) {
      final cur = List<int>.filled(b.length + 1, 0);
      for (var j = 1; j <= b.length; j++) {
        cur[j] = a[i - 1] == b[j - 1] ? prev[j - 1] + 1 : (prev[j] > cur[j - 1] ? prev[j] : cur[j - 1]);
      }
      prev = cur;
    }
    return prev[b.length];
  }
}
