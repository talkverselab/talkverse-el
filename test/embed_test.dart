import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vietnamese_universe/core/embed_env.dart';
import 'package:vietnamese_universe/embed.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('옛 저장 이름을 vi_ 로 한 번 옮기고, 학습자 이름은 그대로 둔다', () async {
    SharedPreferences.setMockInitialValues({'dialect': 'north', 'done_episodes': ['r1:a'], 'learner_name': 'Min', 'iap_owned2': '{}'});
    await migrateStorage();
    final p = await SharedPreferences.getInstance();
    expect(p.getString('vi_dialect'), 'north');
    expect(p.getStringList('vi_done_episodes'), ['r1:a']);
    expect(p.getString('vi_iap_owned2'), '{}');
    expect(p.containsKey('dialect'), false);
    expect(p.getString('learner_name'), 'Min');
    expect(p.getBool('vi_storage_migrated_v1'), true);
  });
  test('통합 모드 경로·글꼴·client', () {
    Embed.embedded = true;
    expect(assetPath('assets/x.json'), 'packages/vietnamese_universe/assets/x.json');
    expect(audioPrefix, 'packages/vietnamese_universe/assets/');
    expect(fontName('BeVietnamPro'), 'packages/vietnamese_universe/BeVietnamPro');
    Embed.embedded = false;
    expect(assetPath('assets/x.json'), 'assets/x.json');
  });
}
