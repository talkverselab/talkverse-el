import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vietnamese_universe/core/app_prefs.dart';
import 'package:vietnamese_universe/data/models/dialogue.dart';
import 'package:vietnamese_universe/services/content_sync.dart';
import 'package:vietnamese_universe/services/dialogue_audio.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('음성이 있는 줄은 음성 본문을 쓰고, 없으면 번들 본문', () {
    ContentSync.instance.audioIndex = {
      'south': {
        'e': {
          1: {'m': const AudioLine('audio/vi/e/01_m.mp4?v=1', 1000, 'Chào Min', '짜오 민', '안녕 민'), 'f': const AudioLine('audio/vi/e/01_f.mp4?v=1', 1000, 'Chào Min em', '짜오 민 엠', '안녕')},
        },
      },
    };
    AppPrefs.dialect = Dialect.south;
    AppPrefs.learnerGender.value = 'male';
    const l = DialogueLine(ep: 'e', num: 1, sp: 'B', vi: 'Chào {name}', ko: '안녕 {name}');
    const none = DialogueLine(ep: 'e', num: 2, sp: 'B', vi: 'Dạ {name}', ko: '네');
    expect(l.viText, 'Chào Min');
    expect(l.hasName, false);
    expect(none.hasName, true);
    AppPrefs.learnerGender.value = 'female';
    expect(l.viText, 'Chào Min em');
    AppPrefs.dialect = Dialect.north;
    expect(DialogueAudio.line('e', 1), null);
    expect(l.hasName, true);
    expect(jsonEncode(1), '1');
  });
}
