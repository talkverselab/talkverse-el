import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talkverse_pitch/talkverse_pitch.dart';
import 'package:vietnamese_universe/screens/home_shell_screen.dart';
import 'package:vietnamese_universe/screens/tone_drill_screen.dart';
import 'package:vietnamese_universe/services/pitch_coach.dart';

/// 성조 부호에서 성조 번호(자료 생성기와 같은 규칙).
int toneOf(String syl) {
  const marks = {0x0300: 2, 0x0301: 3, 0x0309: 4, 0x0303: 5, 0x0323: 6};
  const pre = {
    'àằầèềìòồờùừỳ': 2, 'áắấéếíóốớúứý': 3, 'ảẳẩẻểỉỏổởủửỷ': 4, 'ãẵẫẽễĩõỗỡũữỹ': 5, 'ạặậẹệịọộợụựỵ': 6,
  };
  for (final r in syl.toLowerCase().runes) {
    if (marks.containsKey(r)) return marks[r]!;
    final ch = String.fromCharCode(r);
    for (final e in pre.entries) {
      if (e.key.contains(ch)) return e.value;
    }
  }
  return 1;
}

/// 두 음절을 주어진 곡선(반음)으로 합성한 소리 → 음높이 기록.
PitchTrack synth(List<List<double>> syllables, {double baseHz = 180}) {
  const sr = 16000;
  final out = <double>[];
  var phase = 0.0;
  void silence(double sec) => out.addAll(List.filled((sec * sr).round(), 0.0));
  silence(0.15);
  for (final st in syllables) {
    final n = (0.32 * sr).round();
    for (var i = 0; i < n; i++) {
      final p = i / (n - 1) * (st.length - 1), j = p.floor().clamp(0, st.length - 2);
      final v = st[j] + (st[j + 1] - st[j]) * (p - j);
      final hz = baseHz * math.pow(2, v / 12);
      phase += 2 * math.pi * hz / sr;
      final env = math.min(1.0, math.min(i, n - 1 - i) / (0.03 * sr));
      out.add(0.5 * env * (math.sin(phase) + 0.4 * math.sin(2 * phase) + 0.2 * math.sin(3 * phase)));
    }
    silence(0.12);
  }
  silence(0.1);
  return const PitchTracker().track(Float64List.fromList(out));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('자료: 조합 36칸, 낱말은 칸의 성조 그대로·겹치지 않음, 문장은 지금 회화 대사와 같고 기준 곡선 50점', () async {
    SharedPreferences.setMockInitialValues({});
    final d = ToneDrillData.parse(File(PitchCoach.asset).readAsStringSync());
    expect(d.combos.length, 36);
    expect({for (final c in d.combos) c.cell}, {for (var a = 1; a <= 6; a++) for (var b = 1; b <= 6; b++) '$a-$b'});
    final eps = <String, Map<String, dynamic>>{};
    Map<String, dynamic> ep(String dialect, String id) => eps.putIfAbsent('$dialect/$id', () {
          final f = Directory('assets/data/dialogues/$dialect/R1').listSync(recursive: true).whereType<File>().firstWhere((f) => f.path.endsWith('/$id.json'));
          return jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
        });
    final seen = <String>{};
    var south = 0, north = 0;
    for (final c in d.combos) {
      expect(c.rounds, isNotEmpty, reason: c.cell);
      expect(c.rounds.length, lessThanOrEqualTo(3));
      for (final r in c.rounds) {
        expect(r.words.length, 4, reason: c.cell);
        for (final w in r.words) {
          expect(w.syllables.length, 2, reason: w.vi);
          expect(w.rd.split(' ').length, 2, reason: w.vi);
          expect(w.ko, isNotEmpty);
          expect('${toneOf(w.syllables[0])}-${toneOf(w.syllables[1])}', c.cell, reason: w.vi);
          expect(w.cell, c.cell, reason: w.vi);
          expect(seen.add(w.vi.toLowerCase()), isTrue, reason: '겹침 ${w.vi}');
        }
        for (final (dialect, s) in [('south', r.south), ('north', r.north)]) {
          if (s == null) continue;
          dialect == 'south' ? south++ : north++;
          final t = (ep(dialect, s.ep)['turns'] as List).cast<Map<String, dynamic>>().firstWhere((t) => t['num'] == s.turn);
          expect(s.vi, t['tl'], reason: '$dialect ${s.ep}#${s.turn} 옛 대사');
          expect(s.ref.st.length, 50);
          expect(s.ref.duration, greaterThan(0.4));
        }
      }
    }
    expect(south, d.combos.fold<int>(0, (a, c) => a + c.rounds.length)); // 남부는 묶음마다 문장이 있다
    expect(north, greaterThan(20)); // 북부는 회화가 적어 없는 묶음이 있다
    // 자주 쓰는 짧은 문장 100개 — 길이별 묶음, 겹치지 않고, 성조는 글자의 성조 부호 그대로
    expect(d.phrasesByAddr.keys.toSet(), {'em', 'anh', 'chi', 'toi'});
    expect(d.phrasesBy.keys.toSet(), {'south', 'north'});
    expect(d.phrasesBy['north']!['em']!.expand((p) => p.words).length, 100);
    expect(d.phrasesByAddr['anh']!.expand((p) => p.words).length, 98);
    final ph = <String>{};
    for (final p in d.phrasesByAddr['em']!) {
      for (final r in p.rounds) {
        expect(r.words.length, inInclusiveRange(2, 5), reason: p.title);
        expect(r.sentence, isNull);
        for (final w in r.words) {
          expect(ph.add(w.vi), isTrue, reason: '겹침 ${w.vi}');
          expect(w.tones.length, w.syllables.length, reason: w.vi);
          expect(w.rd.split(' ').length, w.syllables.length, reason: w.vi);
          expect([for (final x in w.syllables) toneOf(x)], w.tones, reason: w.vi);
        }
      }
    }
    expect(ph.length, 100);
    expect(d.phrasesByAddr['em']!.map((p) => p.title).toList(), ['2음절 문장', '3음절 문장', '4음절 문장', '5–6음절 문장']);
    // 12세 이용가 — 술자리 낱말은 넣지 않는다
    for (final z in ['cụng ly', 'cạn ly', 'chạm cốc', 'nhậu ốc']) {
      expect(seen.contains(z), isFalse, reason: z);
    }
  });

  test('목표 곡선: 남부는 hỏi·ngã 가 같은 모양, 북부는 다르다 — 이름·안내에 그대로', () {
    expect(idealTone(4, south: true), idealTone(5, south: true));
    expect(idealTone(4, south: false), isNot(idealTone(5, south: false)));
    expect(idealTone(1, south: true).length, 20);
    expect(surfaceLabel(5, south: true), 'ngã → hỏi처럼');
    expect(surfaceLabel(5, south: false), 'ngã');
    expect(surfaceLabel(3, south: true), 'sắc');
    expect(dialectNote([1, 3], south: true), isNull);
    expect(dialectNote([5, 1], south: true), contains('같은 소리'));
    expect(dialectNote([5, 1], south: false), contains('끊겼다가'));
    expect(dialectNote([1, 6], south: false), contains('짧게'));
    expect(comboName('1-3'), 'ngang + sắc');
    expect(comboReading('2-5', south: true), contains('hỏi'));
    expect(comboReading('2-5', south: false), isNull);
    expect(comboReading('1-3', south: true), isNull);
  });

  test('참고 점수: 합성한 소리 — 목표 모양대로 낸 음절이 다른 모양으로 낸 음절보다 높다, 소리가 없으면 빈 결과', () {
    final right = PitchCoach.scoreTrack(synth([toneKnots(3, south: false), toneKnots(2, south: false)]), [3, 2], south: false, speakerMedianHz: 180);
    expect(right.valid, isTrue);
    expect(right.syllables.length, 2);
    final wrong = PitchCoach.scoreTrack(synth([toneKnots(2, south: false), toneKnots(3, south: false)]), [3, 2], south: false, speakerMedianHz: 180);
    expect(wrong.valid, isTrue);
    for (var i = 0; i < 2; i++) {
      expect(right.syllables[i].score!, greaterThan(0.6), reason: '맞게 낸 음절 $i');
      expect(right.syllables[i].score!, greaterThan(wrong.syllables[i].score! + 0.2), reason: '음절 $i');
    }
    final silent = PitchCoach.scoreTrack(const PitchTracker().track(Float64List(16000)), [1, 1], south: true);
    expect(silent.valid, isFalse);
  });

  test('연습 기록: 하루 한 번만 세고 5일이면 끝, 저장 키는 언어 접두(vi_)', () async {
    SharedPreferences.setMockInitialValues({});
    final pc = PitchCoach.instance..resetForTest();
    var day = DateTime(2026, 11, 25);
    pc.now = () => day;
    addTearDown(() => pc.now = DateTime.now);
    expect(await pc.days('cảm ơn'), 0);
    await pc.countPractice('cảm ơn');
    await pc.countPractice('cảm ơn');
    expect(await pc.days('cảm ơn'), 1);
    for (var i = 0; i < 6; i++) {
      day = day.add(const Duration(days: 1));
      await pc.countPractice('cảm ơn');
    }
    expect(await pc.days('cảm ơn'), PitchCoach.daysToFinish);
    final p = await SharedPreferences.getInstance();
    expect(p.getKeys().where((k) => k.contains('pitch_coach_days')).toList(), ['vi_pitch_coach_days_v1']);
    pc.resetForTest();
    expect(await pc.days('cảm ơn'), PitchCoach.daysToFinish); // 다시 읽어도 남아 있다
  });

  testWidgets('화면: 홈 기초 줄에 성조연습, 조합 36칸이 뜨고, 묶음 화면이 채운 그래프로 그려진다', (t) async {
    SharedPreferences.setMockInitialValues({});
    PitchCoach.instance.resetForTest();
    // 테스트 환경에는 기기 TTS·오디오가 없다 — 채널만 받아 준다
    for (final ch in ['flutter_tts', 'xyz.luan/audioplayers', 'xyz.luan/audioplayers.global']) {
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(MethodChannel(ch), (c) async => c.method == 'getVoices' ? [] : 1);
    }
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: HomeShellScreen()));
    await t.pump(const Duration(milliseconds: 300));
    // 정규과정(L0~L4·절벽 단어)이 위에 있어 기초 줄은 아래로 내려가 있다
    await t.scrollUntilVisible(find.text('성조연습'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('성조연습'), findsOneWidget);
    final d = (await t.runAsync(() => PitchCoach.instance.data()))!;
    await t.pumpWidget(const MaterialApp(home: ToneDrillHubScreen()));
    for (var i = 0; i < 10; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump();
    }
    expect(find.text('준비: 한 음절 성조'), findsOneWidget);
    expect(find.text('앞 음절 ngang'), findsOneWidget);
    expect(find.text('자주 쓰는 짧은 문장'), findsNothing); // 묶음을 뺌(2026-12-03)
    expect(find.textContaining('ngã', skipOffstage: false), findsNothing); // 남부는 ngã 칸이 없다
    expect(t.takeException(), isNull);
    final combo = d.combos.firstWhere((c) => c.cell == '5-2'); // ngã + huyền — 남부 안내가 붙는 조합
    final key = GlobalKey();
    await t.pumpWidget(MaterialApp(home: RepaintBoundary(key: key, child: ToneRoundScreen(title: comboName(combo.cell), round: combo.rounds[0], onNext: () {}))));
    await t.pump(const Duration(milliseconds: 300));
    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('target-graph')), findsOneWidget); // 말하기 전에도 목표 곡선이 보인다
    expect(find.byKey(const ValueKey('dialect-note')), findsOneWidget);
    expect(find.text('따라 말하기'), findsOneWidget);
    final out = Platform.environment['TONE_SHOT'];
    if (out != null) {
      await t.runAsync(() async {
        final img = await (key.currentContext!.findRenderObject() as RenderRepaintBoundary).toImage(pixelRatio: 2);
        final b = await img.toByteData(format: ui.ImageByteFormat.png);
        File(out).writeAsBytesSync(b!.buffer.asUint8List());
      });
    }
  });
}
