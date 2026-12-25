import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:greek_universe/data/repositories/alphabet_repository.dart';
import 'package:greek_universe/screens/alphabet_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('가르치는 차례: 모양이 다른 글자 10 → 소리가 다른 글자 6 → 그대로 읽는 글자 8 → 두 글자 소리·강세 16', () async {
    final (_, units) = await AlphabetRepository.instance.sounds();
    expect(AlphabetRepository.instance.steps.map((s) => s.$1), [1, 2, 3, 4]);
    expect(units.where((u) => u.step == 1).map((u) => u.glyph), ['γ', 'δ', 'θ', 'λ', 'ξ', 'π', 'σ', 'φ', 'ψ', 'ω']);
    expect(units.where((u) => u.step == 2).map((u) => u.glyph), ['β', 'η', 'ν', 'ρ', 'υ', 'χ']);
    expect([for (final n in [3, 4]) units.where((u) => u.step == n).length], [8, 16]);
    for (final u in units) {
      expect(u.examples, isNotEmpty, reason: u.key);
      expect(u.tones, isEmpty, reason: u.key); // 그리스어에는 성조가 없다
      expect(u.examples.map((e) => e.w).toSet().intersection({'κρασί', 'μπύρα', 'τσιγάρο'}), isEmpty); // 12세(12-25)
    }
  });

  for (final w in [360.0, 820.0]) {
    testWidgets('글자와 발음 화면 $w', (t) async {
      t.view.physicalSize = Size(w, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      AlphabetScreen.muted = true;
      // 테스트 환경에는 기기 TTS·오디오가 없다 — 채널만 받아 준다
      for (final ch in ['flutter_tts', 'xyz.luan/audioplayers', 'xyz.luan/audioplayers.global', 'xyz.luan/audioplayers.global/events']) {
        t.binding.defaultBinaryMessenger.setMockMethodCallHandler(MethodChannel(ch), (c) async => c.method == 'getVoices' ? [] : 1);
      }
      await t.runAsync(() => AlphabetRepository.instance.sounds());
      await t.pumpWidget(const MaterialApp(home: AlphabetScreen()));
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('γ'), findsWidgets);
      expect(find.textContaining('성조', skipOffstage: false), findsNothing);
      expect(find.text('북부', skipOffstage: false), findsNothing);
      await t.scrollUntilVisible(find.text('이렇게 읽어요'), 200, scrollable: find.byType(Scrollable).at(1));
      expect(find.text('이렇게 읽어요'), findsOneWidget);
      for (final n in [2, 3, 4]) {
        await t.tap(find.byKey(ValueKey('alpha-step-$n')));
        await t.pump(const Duration(milliseconds: 400));
        expect(t.takeException(), anyOf(isNull, isA<MissingPluginException>())); // 소리 재생기만 없음(채널 이름이 재생기마다 달라 받아 줄 수 없다)
      }
    });
  }
}
