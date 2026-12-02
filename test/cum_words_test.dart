import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vietnamese_universe/core/app_prefs.dart';
import 'package:vietnamese_universe/data/models/dialogue.dart';
import 'package:vietnamese_universe/widgets/episode_word_intro.dart';
import 'package:vietnamese_universe/widgets/tone_text.dart';

void main() {
  testWidgets('누적 단어 포함: 손금 첫 문장에서 tay·bà·coi·cho·nha·con 에 노란 줄', (t) async {
    SharedPreferences.setMockInitialValues({});
    await t.runAsync(() => EpisodeWordIntro.cliffWords());
    const yellow = Color(0xFFF5B800);
    List<String> marked() => [
          for (final w in t.widgetList<Text>(find.byType(Text)))
            if (w.style?.decorationColor == yellow) w.data!,
        ];
    AppPrefs.showCum.value = false;
    await t.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: ToneText(text: 'Đưa tay đây bà coi cho nha con.', style: TextStyle(fontSize: 16), lemmas: [Lemma('Đưa', 'đưa', ''), Lemma('đây', 'đây', '')]),
      ),
    ));
    await t.pump();
    expect(marked(), isEmpty);
    AppPrefs.showCum.value = true;
    await t.pump();
    await t.pump();
    expect(marked(), ['tay', 'bà', 'coi', 'cho', 'nha', 'con']);
    AppPrefs.showCum.value = false;
  });
}
