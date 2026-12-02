import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vietnamese_universe/screens/speaking_practice_screen.dart';
import 'package:vietnamese_universe/services/speak_match.dart';

void main() {
  test('판정: 음절 단위, 부호·대소문자 무시, 3음절 이하는 전부 맞아야', () {
    expect(SpeakMatch.pass('Nhà vệ sinh ở đâu?', 'nhà vệ sinh ở đâu'), isTrue);
    expect(SpeakMatch.pass('Em không biết nói tiếng Việt.', 'em không biết nói tiếng'), isTrue); // 6 중 5
    expect(SpeakMatch.pass('Em không biết nói tiếng Việt.', 'em không biết'), isFalse);
    expect(SpeakMatch.pass('Cảm ơn nha.', 'cảm ơn'), isFalse);
    expect(SpeakMatch.pass('Dạ.', 'Dạ'), isTrue);
    // 성조가 다르면 다른 낱말
    expect(SpeakMatch.score('ma má mà', 'ma ma ma'), closeTo(1 / 3, 0.01));
    // 분리형 성조 부호도 같은 글자로
    expect(SpeakMatch.words('má'), ['má']);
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
