import 'package:shared_preferences/shared_preferences.dart';

/// 방언 — 모든 화면은 공통, 콘텐츠(DB)만 이 값으로 북/남 열을 골라 참조한다.
enum Dialect { south, north }

/// 앱 전역 설정(방언). shared_preferences로 영속.
class AppPrefs {
  AppPrefs._();

  static Dialect dialect = Dialect.south; // 기본 남부
  static bool dialectChosen = false;

  static const _key = 'dialect';

  /// 앱 시작 시 1회 로드 (main에서 runApp 전에 호출).
  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final v = p.getString(_key);
    if (v == 'north') {
      dialect = Dialect.north;
      dialectChosen = true;
    } else if (v == 'south') {
      dialect = Dialect.south;
      dialectChosen = true;
    }
  }

  static Future<void> setDialect(Dialect d) async {
    dialect = d;
    dialectChosen = true;
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, d == Dialect.north ? 'north' : 'south');
  }

  static bool get isSouth => dialect == Dialect.south;

  /// 'south' | 'north' — 콘텐츠 region 필드와 비교용.
  static String get regionKey => isSouth ? 'south' : 'north';

  static String get label => isSouth ? '남부' : '북부';
}
