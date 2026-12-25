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
      '그림·음성 내려받기',
      '그림·음성을 내려받는 중',
      '회화 음성과 그림을 기기에 받아 두면 기다리지 않고 바로 듣고 볼 수 있어요.',
      '파일 436개 · 약 20MB',
      '와이파이에서 받기를 권해요. 「나중에」를 고르면 받지 않고, 설정에서 언제든 받을 수 있어요.',
      '지금 받기',
      '나중에',
      '그만 받고 앱 열기',
      '파일 3개를 받지 못했어요.',
      '다시 받기',
      '앱 열기',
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
