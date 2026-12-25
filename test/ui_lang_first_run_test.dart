import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:greek_universe/core/embed_env.dart';
import 'package:greek_universe/core/ui_lang.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final dir = Directory.systemTemp.createTempSync('ui_lang_first');
  setUpAll(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path));
  tearDownAll(() => dir.deleteSync(recursive: true));

  test('첫 실행 — 고른 값이 없으면 기기 언어로 짐작하고 고르기 화면은 그대로 나온다', () async {
    SharedPreferences.setMockInitialValues({});
    await UiLang.init();
    expect(UiLang.guess(), 'en'); // 시험 기기 = en_US
    expect(UiLang.code, 'en');
    expect(UiLang.notifier.value, 'en');
    expect(UiLang.chosen, isFalse);
    for (final s in [
      '그리스어 유니버스',
      '그림 내려받는 중',
      '처음 한 번만 그림을 내려받습니다. 다음부터는 바로 열립니다.',
      '3 / 120   ·   그림 120장 · 약 45MB',
      '나중에 — 앱 먼저 열기(뒤에서 계속 받음)',
      '언어를 골라 주세요',
    ]) {
      expect(UiLang.tr(s), isNot(matches(RegExp('[가-힣]'))), reason: s);
    }
  });

  test('고른 값이 있으면 기기 언어와 상관없이 그것을 쓴다', () async {
    SharedPreferences.setMockInitialValues({pk('ui_lang'): 'ko'});
    await UiLang.init();
    expect(UiLang.code, 'ko');
    expect(UiLang.chosen, isTrue);
  });

  test('기기 언어 짐작 — 한국어는 한국어, 없는 말은 영어', () {
    expect(UiLang.guess(const Locale('ko', 'KR')), 'ko');
    expect(UiLang.guess(const Locale('ja', 'JP')), 'ja');
    expect(UiLang.guess(const Locale('zh', 'TW')), 'zh-Hant');
    expect(UiLang.guess(const Locale('tl', 'PH')), 'fil');
    expect(UiLang.guess(const Locale('sv', 'SE')), 'en');
  });

  test('짐작한 말을 그대로 골라도 「골랐음」으로 남는다(알림이 없어도 다음 화면은 onDone 이 연다)', () async {
    SharedPreferences.setMockInitialValues({});
    await UiLang.init();
    await UiLang.set(UiLang.guess());
    expect(UiLang.chosen, isTrue);
    expect((await SharedPreferences.getInstance()).getString(pk('ui_lang')), 'en');
  });
}
