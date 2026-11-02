// 편 화면(만화책 읽기형 리더) 확인용 스크린샷 흐름 — Grok UX 시안 01 적용 검증(2026-11-02).
// 실행: python3 tools/pane_shots.py <UDID> <출력폴더> integration_test/episode_pane_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vietnamese_universe/core/app_prefs.dart';
import 'package:vietnamese_universe/core/theme.dart';
import 'package:vietnamese_universe/screens/home_shell_screen.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  Future<void> wait(WidgetTester t, int ms) async {
    final end = DateTime.now().add(Duration(milliseconds: ms));
    while (DateTime.now().isBefore(end)) {
      await t.pump(const Duration(milliseconds: 100));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  Future<void> shot(WidgetTester t, String name) async {
    await wait(t, 1500);
    // ignore: avoid_print
    print('SHOT:$name');
    await wait(t, 2500);
  }

  testWidgets('episode pane', timeout: const Timeout(Duration(minutes: 8)), (t) async {
    await AppPrefs.load();
    await AppPrefs.setDialect(Dialect.south);
    await t.pumpWidget(MaterialApp(theme: AppTheme.light(), home: const HomeShellScreen()));
    await wait(t, 1500);
    await shot(t, '10_home_today_cut');

    // 지도 홈(시안 03): 시장 핀 → 오른쪽 칸에 편 목록
    await t.tap(find.text('시장').first);
    await wait(t, 1200);
    await shot(t, '09_home_map_market');
    // 새 남부 회화(시장 시범편) → 장면 컷(서버 그림)이 리더에 나오는지
    await t.tap(find.textContaining('할 줄 아네').first);
    await wait(t, 4000);
    await shot(t, '09b_new_episode_scene');
    await t.tap(find.byIcon(Icons.arrow_back_rounded).first);
    await wait(t, 1200);
    if (find.byType(BottomSheet).evaluate().isNotEmpty) {
      await t.tapAt(const Offset(20, 120)); // 폰: 장소 시트 닫기
      await wait(t, 800);
    }

    await t.scrollUntilVisible(find.text('기초 회화'), 300, scrollable: find.byType(Scrollable).first); // 지도 아래로 밀려남(폰은 화면 밖이라 아직 안 그려짐)
    await wait(t, 500);
    await t.tap(find.text('기초 회화').first);
    await wait(t, 1200);
    await shot(t, '11_list_south');

    await t.tap(find.text('북부').first); // 북부판 없음 → 안내 줄
    await wait(t, 800);
    await shot(t, '12_list_north_missing');
    await t.tap(find.text('남부').first);
    await wait(t, 600);

    await t.tap(find.textContaining('첫인사').first);
    await wait(t, 1500);
    await shot(t, '13_episode_reader');

    await t.tap(find.text('재생').first);
    await wait(t, 4500);
    await shot(t, '14_episode_playing');
    await t.tap(find.text('일시정지').first);
    await wait(t, 400);

    // 성조 팝업: 캡션의 성조 글자(ạ 등) 탭 — 첫 줄 'Chào em' 의 à
    final tone = find.text('à');
    if (tone.evaluate().isNotEmpty) {
      await t.tap(tone.first);
      await wait(t, 800);
      await shot(t, '15_tone_popup');
      await t.tap(find.text('닫기').first);
      await wait(t, 400);
    }

    await t.tap(find.text('독음').first); // 독음 끄기
    await wait(t, 500);
    await shot(t, '16_reader_no_read');
  });
}
