import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vietnamese_universe/data/repositories/dialogue_repository.dart';
import 'package:vietnamese_universe/widgets/episode_grammar_intro.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('문법 한 장: 편마다 문법 사항이 뽑히고 안내 문구가 있다', () async {
    SharedPreferences.setMockInitialValues({});
    final pts = await EpisodeGrammarIntro.points();
    expect(pts.length, greaterThan(30));
    expect(EpisodeGrammarIntro.note, contains('외우지 마세요'));
    final eps = await DialogueRepository.fresh.load();
    var none = 0;
    final seen = <String, int>{};
    for (final d in eps) {
      final h = EpisodeGrammarIntro.hitsOf(d, pts);
      if (h.isEmpty) none++;
      expect(h.length, lessThanOrEqualTo(EpisodeGrammarIntro.max));
      for (final x in h) {
        seen[x.point.id] = (seen[x.point.id] ?? 0) + 1;
      }
    }
    expect(none, 0);
  });
}
