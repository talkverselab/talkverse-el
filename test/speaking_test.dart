import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:greek_universe/screens/speaking_practice_screen.dart';
import 'package:greek_universe/services/speak_match.dart';

void main() {
  test('판정: 낱말 단위, 강세·대소문자·문장부호 무시, 3낱말 이하는 전부 맞아야', () {
    expect(SpeakMatch.pass('Πού είναι το μετρό;', 'που ειναι το μετρο'), isTrue);
    expect(SpeakMatch.pass('Δεν μιλάω καλά ελληνικά ακόμα.', 'δεν μιλάω καλά ελληνικά'), isTrue); // 5 중 4
    expect(SpeakMatch.pass('Δεν μιλάω καλά ελληνικά ακόμα.', 'δεν μιλάω καλά'), isFalse);
    expect(SpeakMatch.pass('Ευχαριστώ πολύ.', 'ευχαριστώ'), isFalse);
    expect(SpeakMatch.pass('Ναι.', 'ναι'), isTrue);
    expect(SpeakMatch.words('ο φίλος'), SpeakMatch.words('Ο ΦΙΛΟΣ')); // 끝 시그마
    expect(SpeakMatch.words('μι\u0301α'), SpeakMatch.words('μία')); // 분리형 강세
  });

  test('메달: 80% 축하 · 100% 클리어 · 세 단계 모두면 투썸·마스터', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await SpeakMedals.record('t', 1, 80), ['🎉 축하 메달']);
    expect(await SpeakMedals.record('t', 1, 70), isEmpty); // 최고 기록만
    expect(await SpeakMedals.record('t', 2, 90), ['🎉 축하 메달']);
    expect(await SpeakMedals.record('t', 3, 100), ['🏅 클리어 메달', '👍 투썸 메달']);
    await SpeakMedals.record('t', 1, 100);
    expect(await SpeakMedals.record('t', 2, 100), ['🏅 클리어 메달', '👑 마스터 메달']);
    expect(SpeakMedals.master(await SpeakMedals.rates('t')), isTrue);
  });

  testWidgets('학습한 회화가 없으면 안내와 예시 10문장', (t) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(const MaterialApp(home: SpeakingPracticeScreen()));
    await t.pumpAndSettle();
    expect(find.text('예시 10문장'), findsOneWidget);
    expect(find.text('3초'), findsOneWidget);
  });
}
