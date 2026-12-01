import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vietnamese_universe/core/app_prefs.dart';
import 'package:vietnamese_universe/core/vi_text.dart';
import 'package:vietnamese_universe/screens/keyboard_practice_screen.dart';

/// 키보드 연습 — Telex 치는 순서, 합친 꼴·푼 꼴을 같은 글로 보기, 자료, 따라 쓰기 화면.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Telex 치는 순서', () {
    expect(telexOf('việt'), 'vieetj');
    expect(telexOf('được'), 'dduowcj');
    expect(telexOf('không'), 'khoong');
    expect(telexOf('ngã'), 'ngax');
    expect(telexOf('hỏi'), 'hoir');
    expect(telexOf('nặng'), 'nawngj');
    expect(telexOf('ơi'), 'owi');
    expect(telexOf('Cảm ơn nhiều nha.'), 'camr own nhieeuf nha');
    expect(telexOf('đi đâu'), 'ddi ddaau');
  });

  test('견주기 — 대소문자·문장부호·합친 꼴과 부호가 따로 붙은 꼴은 같은 글, 성조가 다르면 다른 글', () {
    expect(viSame('Cảm ơn.', 'cảm ơn'), isTrue);
    expect(viSame('viê\u{0323}t', 'việt'), isTrue); // ê + 아래 점
    expect(viSame('vie\u{0323}\u{0302}t', 'việt'), isTrue); // 부호 순서가 달라도
    expect(viSame('viet', 'việt'), isFalse);
    expect(viSame('ma', 'má'), isFalse);
    expect(viSame('má', 'mà'), isFalse);
    expect(viSame('  Đi   đâu  đó? ', 'đi đâu đó'), isTrue);
    expect(viSame('di dau', 'đi đâu'), isFalse);
  });

  test('자료 — 단어는 절벽 1–115위(거친 말 뺌) 20개씩, 문장은 100 + 100, 치는 순서가 모두 나온다', () {
    final sets = KeyboardData.parse(File(KeyboardData.wordAsset).readAsStringSync(), File(KeyboardData.sentenceAsset('em')).readAsStringSync());
    final words = sets.where((s) => s.id.startsWith('w')).toList();
    final sents = sets.where((s) => !s.id.startsWith('w')).toList();
    expect(words.expand((s) => s.items).length, inInclusiveRange(105, 115));
    expect(words.expand((s) => s.items).any((w) => KeyboardData.skip.contains(w.vi)), isFalse);
    expect(sents.where((s) => s.id.startsWith('l0_')).expand((s) => s.items).length, 100);
    expect(sents.where((s) => s.id.startsWith('l0plus_')).expand((s) => s.items).length, 100);
    for (final it in sets.expand((s) => s.items)) {
      expect(it.ko, isNotEmpty, reason: it.vi);
      expect(RegExp(r'^[a-z ]+$').hasMatch(telexOf(it.vi)), isTrue, reason: '${it.vi} → ${telexOf(it.vi)}');
      expect(viSame(it.vi, it.vi.toUpperCase()), isTrue, reason: it.vi);
    }
  });

  test('자기 호칭 판 — 4개(em·anh·chi·toi), 같은 id 에 호칭만 바뀌고 손위 판은 반말, 영어(tiếng Anh)는 그대로', () {
    Map<String, Map<String, dynamic>> rd(String k) => {
          for (final s in (jsonDecode(File(KeyboardData.sentenceAsset(k)).readAsStringSync())['sets'] as List))
            for (final x in (s['sentences'] as List).cast<Map<String, dynamic>>()) x['id'] as String: x,
        };
    final em = rd('em'), anh = rd('anh'), chi = rd('chi'), toi = rd('toi');
    expect(em.length, 235);
    expect(toi.length, 235);
    expect(anh.length, 233); // Dạ. · Dạ không. 은 손위에게만 쓰는 말
    expect(chi.keys.toSet(), anh.keys.toSet());
    expect(anh.containsKey('s13'), isFalse);
    expect([em['s19']!['vi'], anh['s19']!['vi'], chi['s19']!['vi'], toi['s19']!['vi']], ['Em không biết.', 'Anh không biết.', 'Chị không biết.', 'Tôi không biết.']);
    expect([em['s131']!['vi'], anh['s131']!['vi'], toi['s131']!['vi']], ['Nhà anh ở đâu?', 'Nhà em ở đâu?', 'Nhà bạn ở đâu?']);
    expect(anh['s212']!['vi'], 'Em nói tiếng Anh được không?');
    expect(toi['s212']!['vi'], 'Bạn nói tiếng Anh được không?');
    expect(anh['s19']!['ko'], '나는 몰라.');
    expect(toi['s19']!['ko'], em['s19']!['ko']); // 또래 판은 존댓말 그대로
    expect((em['s19']!['ko'] as String).endsWith('요.'), isTrue);
    expect(anh['s138']!['ko'], '언제 돌아와?');
    expect(anh['s42']!['ko'], '나 먼저 갈게.'); // 「먼저」의 저 는 건드리지 않는다
    for (final m in [em, anh, chi, toi]) {
      for (final x in m.values) {
        expect((x['rd'] as String).split(' ').length, (x['vi'] as String).split(' ').length, reason: x['vi'] as String);
      }
    }
    // 북부판 — 같은 id, 남부 말끝·낱말(nha·vậy·hông·vô·coi·mắc·giùm·ly)이 없다
    Map<String, Map<String, dynamic>> north(String k) => {
          for (final s in (jsonDecode(File(KeyboardData.sentenceAsset(k, false)).readAsStringSync())['sets'] as List))
            for (final x in (s['sentences'] as List).cast<Map<String, dynamic>>()) x['id'] as String: x,
        };
    final nem = north('em'), nanh = north('anh');
    expect(nem.keys.toSet(), em.keys.toSet());
    expect(nanh.keys.toSet(), anh.keys.toSet());
    expect([nem['s24']!['vi'], nem['s13']!['vi'], nem['s91']!['vi'], nanh['s167']!['vi']], ['Sao thế?', 'Vâng.', 'Đắt quá!', 'Vào nhà đi em.']);
    expect(nem['s24']!['ko'], em['s24']!['ko']);
    for (final x in nem.values) {
      expect(RegExp(r'\b(nha|vậy|hông|vô|coi|mắc|giùm|ly|thiệt|tụi|dạ)\b', caseSensitive: false).hasMatch(x['vi'] as String), isFalse, reason: '${x['id']} ${x['vi']}');
      expect((x['rd'] as String).contains('?') && !(x['vi'] as String).contains('?'), isFalse, reason: x['vi'] as String);
    }
    const elder = {'s220', 's302', 's305', 's307', 's308', 's309', 's313'}; // 어른에게 하는 고정 문장은 존댓말 그대로
    for (final x in anh.values.where((x) => !elder.contains(x['id']))) {
      expect(RegExp(r'요[.?!]|세요|니다|오빠|저는|제가').hasMatch(x['ko'] as String), isFalse, reason: '${x['id']} ${x['ko']}');
    }
  });

  testWidgets('화면 — 설명 한 장과 두 묶음 목록, 따라 쓰면 초록이 되고 다음으로 넘어간다', (t) async {
    SharedPreferences.setMockInitialValues({});
    for (final ch in ['flutter_tts', 'xyz.luan/audioplayers', 'xyz.luan/audioplayers.global']) {
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(MethodChannel(ch), (c) async => c.method == 'getVoices' ? [] : 1);
    }
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    AppPrefs.selfAddr.value = 'em'; // 호칭을 이미 정한 상태(안 정했으면 고르는 창이 먼저 뜬다)
    addTearDown(() => AppPrefs.selfAddr.value = '');
    await t.runAsync(() => KeyboardData.load());
    await t.pumpWidget(const MaterialApp(home: KeyboardPracticeScreen()));
    for (var i = 0; i < 6; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump();
    }
    expect(find.text('성조 넣는 법 (Telex)'), findsOneWidget);
    expect(find.text('단어 따라 쓰기'), findsOneWidget);
    await t.scrollUntilVisible(find.text('문장 따라 쓰기'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('문장 따라 쓰기'), findsOneWidget);
    expect(t.takeException(), isNull);
    const set = TypeSet('t', '시험', '', [TypeItem('cảm ơn', '깜 언', '고마워요'), TypeItem('đi', '디', '가다')]);
    await t.pumpWidget(const MaterialApp(home: TypingScreen(set: set)));
    await t.pump();
    expect(find.text('치는 순서  camr own'), findsOneWidget);
    expect(find.text('건너뛰기'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('kbd-input')), 'cảm');
    await t.pump();
    expect((t.widget(find.byKey(const ValueKey('kbd-syl-0'))) as Text).style!.color, const Color(0xFF2FB37F));
    expect(find.text('건너뛰기'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('kbd-input')), 'Cảm ơn');
    await t.pump();
    expect(find.text('다음'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('kbd-next')));
    await t.pump();
    expect(find.text('치는 순서  ddi'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('kbd-input')), 'đi');
    await t.pump();
    await t.tap(find.byKey(const ValueKey('kbd-next')));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pump();
    expect(find.text('2개를 다 쳐 봤어요'), findsOneWidget);
    t.takeException(); // 맞게 치면 소리를 들려주는데, 테스트 환경에는 오디오 이벤트 채널이 없다(MissingPluginException)
  });
}
