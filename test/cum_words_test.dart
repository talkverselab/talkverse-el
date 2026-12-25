import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:greek_universe/core/app_prefs.dart';
import 'package:greek_universe/data/models/dialogue.dart';
import 'package:greek_universe/widgets/episode_word_intro.dart';
import 'package:greek_universe/widgets/tone_text.dart';

void main() {
  testWidgets('누적 단어 포함: 배우는 낱말(칩) 말고 앞 단계 낱말에만 노란 줄', (t) async {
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
        body: ToneText(text: 'Θέλω καφέ και νερό.', style: TextStyle(fontSize: 16), lemmas: [Lemma('Θέλω', 'θέλω', ''), Lemma('καφέ', 'καφές', '')]),
      ),
    ));
    await t.pump();
    expect(marked(), isEmpty);
    AppPrefs.showCum.value = true;
    await t.pump();
    await t.pump();
    expect(marked(), ['και', 'νερό']);
    AppPrefs.showCum.value = false;
  });
}
