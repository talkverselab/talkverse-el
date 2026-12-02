/// 말하기 판정(베트남어) — 음절을 띄어 쓰므로 **낱말(음절) 단위**로 견준다(아랍어앱과 같은 방식, 한국어앱은 글자 단위).
/// 문장부호·대소문자는 무시하고, 숫자는 인식기가 「3」/「ba」로 달리 내므로 숫자 토막은 뺀다.
/// 목표 음절 중 순서대로 맞힌 비율 ≥ 0.8 이면 통과, 3음절 이하는 전부 맞아야 통과.
class SpeakMatch {
  SpeakMatch._();

  static const double threshold = 0.8;

  /// 합성형(NFC)으로 맞춘다 — 인식기가 성조 부호를 분리형으로 줄 때가 있다.
  static const _compose = {
    '̀': 'aàeèiìoòuùyỳâầêềôồăằơờưừ',
    '́': 'aáeéiíoóuúyýâấêếôốăắơớưứ',
    '̃': 'aãeẽiĩoõuũyỹâẫêễôỗăẵơỡưữ',
    '̉': 'aảeẻiỉoỏuủyỷâẩêểôổăẳơởưử',
    '̣': 'aạeẹiịoọuụyỵâậêệôộăặơợưự',
  };

  static String _nfc(String s) {
    if (!s.contains(RegExp('[\u0300\u0301\u0303\u0309\u0323]'))) return s;
    final out = <String>[];
    for (final c in s.split('')) {
      final table = _compose[c];
      if (table != null && out.isNotEmpty) {
        final i = _indexOfPair(table, out.last);
        if (i >= 0) {
          out[out.length - 1] = table[i + 1];
          continue;
        }
      }
      out.add(c);
    }
    return out.join();
  }

  static int _indexOfPair(String table, String base) {
    for (var i = 0; i + 1 < table.length; i += 2) {
      if (table[i] == base) return i;
    }
    return -1;
  }

  static List<String> words(String s) => _nfc(s.toLowerCase())
      .replaceAll(RegExp(r'''[.,!?;:…“”"'`()\[\]{}\-–—~]'''), ' ')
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
