import 'package:flutter_test/flutter_test.dart';
import 'package:greek_universe/core/ui_lang.dart';

void main() {
  test('한국어일 때는 그대로', () {
    expect(UiLang.tr('저장'), '저장');
  });
  test('한글이 없으면 그대로', () {
    expect('Γεια σου'.tr, 'Γεια σου');
  });
  test('화면 언어 29개(한국어 맨 앞, 가르치는 말 el 은 없음) · RTL 은 아랍어·페르시아어', () {
    final codes = UiLang.langs.map((l) => l.$1).toList();
    expect(codes.length, 29);
    expect(codes.first, 'ko');
    expect(codes.contains('el'), isFalse);
    expect(codes.sublist(22), ['zh-Hans', 'ru', 'tr', 'pl', 'hu', 'ar', 'fa']);
    expect(codes.where(UiLang.isRtl).toList(), ['ar', 'fa']);
    expect(arrowFwd, '→'); // 한국어 화면
  });
}
