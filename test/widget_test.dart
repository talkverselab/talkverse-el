import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vietnamese_universe/main.dart';
import 'package:vietnamese_universe/data/repositories/alphabet_repository.dart';

void main() {
  testWidgets('App boots to home with bottom nav', (tester) async {
    await tester.pumpWidget(const VietnameseUniverseApp());
    await tester.pumpAndSettle();

    // 홈 인사말 + 하단탭 확인
    expect(find.text('Xin chào! 👋'), findsOneWidget);
    expect(find.text('회화'), findsWidgets);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('알파벳 데이터(29자 + 6성조)가 에셋에서 로드된다', (tester) async {
    // TestWidgetsFlutterBinding 활성화 상태에서 rootBundle 에셋 로드 검증
    final data = await AlphabetRepository.instance.load();

    expect(data.letters.length, 29);
    expect(data.tones.length, 6);
    expect(data.vowels.length, 12);
    expect(data.consonants.length, 17);

    // 대표 글자 Đ 가 자음으로 포함
    final dLetter = data.letters.firstWhere((l) => l.upper == 'Đ');
    expect(dLetter.isVowel, isFalse);
    expect(dLetter.example, 'đi');
  });
}
