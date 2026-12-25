import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:greek_universe/data/models/dialogue.dart';
import 'package:greek_universe/data/repositories/dialogue_repository.dart';
import 'package:greek_universe/screens/dialogue_home_screen.dart';
import 'package:greek_universe/screens/home_shell_screen.dart';

/// 2026-11-25 「일본어 앱처럼 · 회화 도메인은 레벨에 들어가면 · 플러팅·문장 카드는 회화 사이사이」.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('사이사이 끼우기 — 본편 4편마다 하나, 남으면 끝에', () {
    Dialogue d(int i) => Dialogue(id: i, topic: '', title: 't$i', twist: '', lines: const []);
    final base = [for (var i = 0; i < 9; i++) DomainItem.episode(d(i), DialogueRepository.fresh)];
    final extra = [for (var i = 0; i < 3; i++) DomainItem.episode(d(100 + i), DialogueRepository.flirt)];
    final out = interleave(base, extra);
    expect(out.length, 12);
    expect([for (final x in out) x.dialogue!.id], [0, 1, 2, 3, 100, 4, 5, 6, 7, 101, 8, 102]);
    expect(interleave(base, const []).length, 9);
  });

  test('필수 회화 태그 — series 를 빼면 뱃지·맨 위 줄에서 내려간다', () {
    Map<String, dynamic> j(String? series) => {
          'id': 'tv_x', 'title': 't', 'cliff': 'L1', 'domain': ['life'], if (series != null) 'series': series,
          'speakers': {'A': '{name}', 'B': 'b'}, 'turns': [{'num': 1, 'speaker': 'A', 'tl': 'Γεια', 'ko': '안녕'}],
        };
    expect(Dialogue.fromEpisode(j('토크버스 필수 회화'), 1).essential, isTrue);
    expect(Dialogue.fromEpisode(j(null), 1).essential, isFalse);
  });

  // 그리스어앱: 단계는 L1~L3 이고 L3 는 아직 편이 없어 홈에서 숨긴다. L0·북부·옛 묶음(챗 대화·플러팅·문장 카드)은 없다.
  test('단계 = 절벽구간 — 편 파일의 cliff 로 나뉘고, 필수 회화는 L1 맨 위 줄', () async {
    expect([for (final l in DialogueLevel.all) l.code], ['L1', 'L2', 'L3']);
    final all = [for (final l in DialogueLevel.all) await loadDomains(l)];
    int count(Map<String, List<DomainItem>> by) => by.values.expand((x) => x).length;
    expect(count(all[0]), 30); // L1 회화 20 + 필수 회화 10(12-25)
    expect(count(all[1]), 23);
    expect(count(all[2]), 0);
    for (final by in all) {
      expect(by.values.expand((x) => x).every((x) => x.repo == DialogueRepository.fresh), isTrue);
      expect(by.keys.toSet().difference({'travel', 'life', 'love', 'friends', 'work', kEssential}), isEmpty);
    }
    // 서버 원고의 series 가 있는 편은 L1 맨 위 줄로(편 id 는 코드에 없음)
    expect(all[0].keys.first, kEssential);
    expect(all[0][kEssential]!.length, 10);
    expect(all[1].containsKey(kEssential), isFalse);
    expect(domainLabel(kEssential), '토크버스 필수 회화');
    expect(domainLabel('friends'), '친구·문화');
  });

  for (final size in [const Size(300, 800), const Size(390, 844), const Size(1024, 768)]) {
    testWidgets('홈 ${size.width.toInt()}px — 탭 4개·줄 메뉴, 종결사·기능어 타일은 홈에 없다', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(const MaterialApp(home: HomeShellScreen()));
      await t.pump(const Duration(milliseconds: 300));
      expect(t.takeException(), isNull);
      expect(find.text('배우기'), findsWidgets);
      expect(find.text('복습'), findsWidgets);
      expect(find.text('탐색'), findsWidgets);
      expect(find.byKey(const ValueKey('home-l0'), skipOffstage: false), findsNothing); // 그리스어에는 L0 과정이 없다
      expect(find.text('언어감각 익히기'), findsOneWidget);
      expect(find.text('매일 읽으세요'), findsOneWidget);
      // 정규과정 = 언어감각 → L1·L2 → 절벽 단어(사용자 12-02, L3 는 편이 없어 숨김 12-08). 토크버스 커리큘럼·주제별 회화 줄은 없다
      await t.scrollUntilVisible(find.byKey(const ValueKey('home-cliff-words')), 200, scrollable: find.byType(Scrollable).first);
      for (final k in ['home-L1', 'home-L2']) {
        expect(find.byKey(ValueKey(k), skipOffstage: false), findsOneWidget);
      }
      expect(find.byKey(const ValueKey('home-L3'), skipOffstage: false), findsNothing);
      expect(find.text('주제별 회화'), findsNothing);
      expect(find.text('토크버스 커리큘럼'), findsNothing);
      expect(find.text('플러팅 팩'), findsNothing);
      expect(find.text('챗 대화'), findsNothing);
      expect(find.text('종결사'), findsNothing); // 언어감각 익히기 안에만
      expect(find.text('기능어'), findsNothing);
    });
  }

  testWidgets('회화 → 레벨 → 주제 → 편 목록(폰)', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final errs = <String>[];
    final old = FlutterError.onError;
    FlutterError.onError = (d) => errs.add(d.toString(minLevel: DiagnosticLevel.info).split('\n').take(14).join('\n'));
    addTearDown(() => FlutterError.onError = old);
    await t.pumpWidget(const MaterialApp(home: DialogueHomeScreen()));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 800)));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('L1 · 챗으로 갈 수 있는 교두보'), findsOneWidget);
    expect(find.text('L2 · 친구를 만들 수 있는 교두보'), findsOneWidget);
    expect(find.text('연애'), findsNothing); // 주제는 레벨에 들어가야 나온다
    await t.tap(find.byKey(const ValueKey('dlg-level-L2')));
    await t.pump();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pump(const Duration(milliseconds: 500));
    await t.scrollUntilVisible(find.byKey(const ValueKey('dlg-domain-love')), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('연애'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('dlg-domain-love')));
    await t.pump();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('줄'), findsWidgets);
    FlutterError.onError = old;
    expect(errs, isEmpty, reason: errs.join('\n---\n'));
  });
}
