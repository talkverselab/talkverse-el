import 'package:flutter_test/flutter_test.dart';
import 'package:greek_universe/core/ui_lang.dart';

void main() {
  test('한국어일 때는 그대로', () {
    expect(UiLang.tr('저장'), '저장');
  });
  test('한글이 없으면 그대로', () {
    expect('Γεια σου'.tr, 'Γεια σου');
  });
}
