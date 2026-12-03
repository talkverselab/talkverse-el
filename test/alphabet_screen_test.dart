import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vietnamese_universe/data/repositories/alphabet_repository.dart';
import 'package:vietnamese_universe/screens/alphabet_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('가르치는 차례: 모양이 다른 글자 7 → 소리가 다른 글자 → 나머지, 까닭 한 줄', () async {
    final (_, units) = await AlphabetRepository.instance.sounds();
    expect(AlphabetRepository.instance.steps.map((s) => s.$1), [1, 2, 3]); // 세 단계
    expect(units.where((u) => u.step == 1).map((u) => u.glyph), ['ă', 'â', 'ê', 'ô', 'ơ', 'ư', 'đ']);
    expect(units.where((u) => u.step == 2).map((u) => u.glyph).take(3), ['d', 'gi', 'r']);
    for (final u in units.where((u) => u.step <= 2)) {
      expect(u.why, isNotEmpty, reason: u.key);
    }
    expect(units.length, 54);
    // 예시 낱말은 여러 개, 성조별 예시는 여섯 성조
    final aw = units.firstWhere((u) => u.key == 'v_aw');
    expect(aw.examples.length, greaterThanOrEqualTo(8));
    expect(aw.tones['sac']!.length, greaterThan(1));
    expect(aw.examples.first.w, aw.example);
    expect(aw.tones.keys.toSet(), {'ngang', 'huyen', 'sac', 'hoi', 'nga', 'nang'});
    expect(units.firstWhere((u) => u.key == 'f_t').tones.keys.toSet(), {'sac', 'nang'}); // 막히는 받침
    expect(units.firstWhere((u) => u.key == 'c_q').examples, isNotEmpty);
  });

  for (final w in [360.0, 820.0]) {
    testWidgets('글자와 발음 화면 $w', (t) async {
      t.view.physicalSize = Size(w, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      AlphabetScreen.muted = true;
      await t.runAsync(() => AlphabetRepository.instance.sounds());
      await t.pumpWidget(const MaterialApp(home: AlphabetScreen()));
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('ă'), findsNWidgets(2)); // 글자 띠 + 작은 글자 칸
      expect(find.text('Ă'), findsOneWidget); // 큰 글자 칸
      await t.scrollUntilVisible(find.text('이렇게 읽어요'), 200, scrollable: find.byType(Scrollable).at(1));
      expect(find.text('a 위에 반달(˘). 짧은 「아」.'), findsOneWidget);
      await t.scrollUntilVisible(find.text('성조별 예시 낱말 · 남부 · 누르면 읽어 줘요'), 300, scrollable: find.byType(Scrollable).at(1));
      expect(find.text('성조별 예시 낱말 · 남부 · 누르면 읽어 줘요', skipOffstage: false), findsOneWidget);
      expect(find.textContaining('ngã', skipOffstage: false), findsNothing); // 남부는 다섯 줄
      expect(find.byKey(const ValueKey('artic-spot'), skipOffstage: false), findsOneWidget); // 모음에도 빨간 점
      await t.tap(find.byKey(const ValueKey('alpha-pick-v_aa'))); // 글자 띠에서 â 를 고르면 본문이 바뀐다
      await t.pump(const Duration(milliseconds: 400));
      await t.scrollUntilVisible(find.text('이렇게 읽어요'), -200, scrollable: find.byType(Scrollable).at(1));
      expect(find.text('a 위에 고깔(^). 「아」가 아니라 짧은 「어」.'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('alpha-step-2'))); // 2단계 첫 글자 d = 입 단면 그림
      await t.pump(const Duration(milliseconds: 400));
      expect(find.byType(SvgPicture, skipOffstage: false), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('alpha-step-3')));
      await t.pump(const Duration(milliseconds: 400));
      expect(t.takeException(), isNull);
      await t.tap(find.text('북부'));
      await t.pump(const Duration(milliseconds: 400));
      expect(t.takeException(), isNull);
    });
  }
}
