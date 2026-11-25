/// 베트남어 글자 다루기 — 키보드 연습의 입력 견주기·Telex 치는 법.
/// Dart 에는 유니코드 정규화가 없어서, 한 글자로 합쳐진 꼴(ệ)과 부호가 따로 붙은 꼴(e + ̣ + ̂)을 같은 것으로 보려고 직접 푼다.
// 만든 것: 파이썬 unicodedata(NFD) — 베트남어 모음 글자 → 바탕 글자 + 붙는 부호(U+0300 huyền · 0301 sắc · 0309 hỏi · 0303 ngã · 0323 nặng · 0302 ^ · 0306 ˘ · 031B 뿔). 손으로 고치지 말 것.
const Map<String, String> kViDecomp = {
  'à': 'a\u{0300}', 'á': 'a\u{0301}', 'â': 'a\u{0302}', 'ã': 'a\u{0303}', 'è': 'e\u{0300}', 'é': 'e\u{0301}',
  'ê': 'e\u{0302}', 'ì': 'i\u{0300}', 'í': 'i\u{0301}', 'î': 'i\u{0302}', 'ò': 'o\u{0300}', 'ó': 'o\u{0301}',
  'ô': 'o\u{0302}', 'õ': 'o\u{0303}', 'ù': 'u\u{0300}', 'ú': 'u\u{0301}', 'û': 'u\u{0302}', 'ý': 'y\u{0301}',
  'ă': 'a\u{0306}', 'ĕ': 'e\u{0306}', 'ĩ': 'i\u{0303}', 'ĭ': 'i\u{0306}', 'ŏ': 'o\u{0306}', 'ũ': 'u\u{0303}',
  'ŭ': 'u\u{0306}', 'ŷ': 'y\u{0302}', 'ơ': 'o\u{031B}', 'ư': 'u\u{031B}', 'ạ': 'a\u{0323}', 'ả': 'a\u{0309}',
  'ấ': 'a\u{0302}\u{0301}', 'ầ': 'a\u{0302}\u{0300}', 'ẩ': 'a\u{0302}\u{0309}', 'ẫ': 'a\u{0302}\u{0303}', 'ậ': 'a\u{0323}\u{0302}', 'ắ': 'a\u{0306}\u{0301}',
  'ằ': 'a\u{0306}\u{0300}', 'ẳ': 'a\u{0306}\u{0309}', 'ẵ': 'a\u{0306}\u{0303}', 'ặ': 'a\u{0323}\u{0306}', 'ẹ': 'e\u{0323}', 'ẻ': 'e\u{0309}',
  'ẽ': 'e\u{0303}', 'ế': 'e\u{0302}\u{0301}', 'ề': 'e\u{0302}\u{0300}', 'ể': 'e\u{0302}\u{0309}', 'ễ': 'e\u{0302}\u{0303}', 'ệ': 'e\u{0323}\u{0302}',
  'ỉ': 'i\u{0309}', 'ị': 'i\u{0323}', 'ọ': 'o\u{0323}', 'ỏ': 'o\u{0309}', 'ố': 'o\u{0302}\u{0301}', 'ồ': 'o\u{0302}\u{0300}',
  'ổ': 'o\u{0302}\u{0309}', 'ỗ': 'o\u{0302}\u{0303}', 'ộ': 'o\u{0323}\u{0302}', 'ớ': 'o\u{031B}\u{0301}', 'ờ': 'o\u{031B}\u{0300}', 'ở': 'o\u{031B}\u{0309}',
  'ỡ': 'o\u{031B}\u{0303}', 'ợ': 'o\u{031B}\u{0323}', 'ụ': 'u\u{0323}', 'ủ': 'u\u{0309}', 'ứ': 'u\u{031B}\u{0301}', 'ừ': 'u\u{031B}\u{0300}',
  'ử': 'u\u{031B}\u{0309}', 'ữ': 'u\u{031B}\u{0303}', 'ự': 'u\u{031B}\u{0323}', 'ỳ': 'y\u{0300}', 'ỵ': 'y\u{0323}', 'ỷ': 'y\u{0309}',
  'ỹ': 'y\u{0303}',
};

const _tones = {0x0300: 'f', 0x0301: 's', 0x0309: 'r', 0x0303: 'x', 0x0323: 'j'};
const _shape = {0x0302, 0x0306, 0x031B};
bool _isMark(int r) => _tones.containsKey(r) || _shape.contains(r);

/// 견주기용 꼴: 소문자, 글자마다 바탕 글자 + 모양 부호 + 성조 부호 순서로 풀고, 문장부호는 빼고, 공백은 하나로.
String viCanon(String s) {
  final out = StringBuffer();
  final marks = <int>[];
  void flush() {
    marks.sort((a, b) => (_tones.containsKey(a) ? 1 : 0).compareTo(_tones.containsKey(b) ? 1 : 0) != 0
        ? (_tones.containsKey(a) ? 1 : 0).compareTo(_tones.containsKey(b) ? 1 : 0)
        : a.compareTo(b));
    for (final m in marks) {
      out.writeCharCode(m);
    }
    marks.clear();
  }

  var space = false;
  for (final ch in s.toLowerCase().runes) {
    final c = String.fromCharCode(ch);
    final d = kViDecomp[c] ?? c;
    for (final r in d.runes) {
      if (_isMark(r)) {
        marks.add(r);
        continue;
      }
      flush();
      final x = String.fromCharCode(r);
      if (RegExp(r'\s').hasMatch(x)) {
        space = true;
      } else if (RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(x)) {
        if (space && out.isNotEmpty) out.write(' ');
        space = false;
        out.write(x);
      }
    }
  }
  flush();
  return out.toString();
}

/// 두 글이 같은 베트남어인가(대소문자·문장부호·합친 꼴 차이는 무시).
bool viSame(String a, String b) => viCanon(a) == viCanon(b);

/// Telex 로 치는 순서 — 음절마다 글자를 치고 성조 글쇠(s f r x j)를 끝에 친다.
/// â = aa · ă = aw · ê = ee · ô = oo · ơ = ow · ư = uw(ươ 는 uow) · đ = dd.
String telexOf(String text) => text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).map(_telexSyllable).join(' ');

String _telexSyllable(String syl) {
  final out = StringBuffer();
  var tone = '';
  final runes = [for (final ch in syl.toLowerCase().runes) ...(kViDecomp[String.fromCharCode(ch)] ?? String.fromCharCode(ch)).runes];
  for (var i = 0; i < runes.length; i++) {
    final r = runes[i];
    if (_tones.containsKey(r)) {
      tone = _tones[r]!;
    } else if (r == 0x0302) {
      final s = out.toString();
      if (s.isNotEmpty) out.write(s[s.length - 1]); // â ê ô = 같은 글자 한 번 더
    } else if (r == 0x0306 || r == 0x031B) {
      out.write('w');
    } else if (r == 0x0111) {
      out.write('dd'); // đ
    } else if (RegExp(r'[\p{L}]', unicode: true).hasMatch(String.fromCharCode(r))) {
      out.writeCharCode(r);
    }
  }
  return '${out.toString().replaceAll('uwow', 'uow')}$tone';
}
