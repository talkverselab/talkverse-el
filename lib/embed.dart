import 'services/usage.dart';
import 'core/display_feature_inset.dart';
import 'services/dialogue_audio.dart';
import 'services/stt_service.dart';
import 'dart:io';
import 'dart:ui' show PlatformDispatcher;

import 'screens/sense_course_screen.dart' show SenseCourse;
import 'screens/l0_course_screen.dart' show L0Data;
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart' hide Text;
import 'core/tr_text.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'account/account.dart';
import 'account/purchase.dart';
import 'core/app_prefs.dart';
import 'core/embed_env.dart';
import 'core/theme.dart';
import 'data/repositories/dialogue_repository.dart';
import 'screens/dialogue_home_screen.dart' show Domains;
import 'screens/splash_screen.dart';
import 'screens/sync_screen.dart';
import 'services/content_sync.dart';
import 'services/script_sync.dart';

/// 임베드 약속(~/talkverse/talkverse-app/EMBED_GUIDE.md, 2026-11-09) — 단독 앱 main() 과 통합 앱이 같은 두 함수를 쓴다.
/// 통합 앱: `await embedInit(embedded: true); … embedApp(onSwitchLanguage: …)`. 단독: main.dart.
Future<void>? _init;

/// 켤 때 할 일(서버 원고·그림 목록)의 결과 — null 이면 아직 하는 중(시작 화면), 끝나면 내려받기 화면을 띄울지.
final ValueNotifier<bool?> _startup = ValueNotifier(null);

/// 가격표 = ~/talkverse/PRICING.md(사용자 확정 2026-11-09, 평생 2026-11-28 인상) — 앱 할인가(30%)·앱 정가. 스토어 등록은 사용자.
// 그리스어: 상품 ID lang_el_*(vi 복제 때 lang_vi_* 로 남아 있던 것을 12-03 고침). 프로+OPI 는 OPI 메뉴가 없어 팔지 않는다.
const plans = [
  Plan('lang_el_1m', 1, 3900, 5500),
  Plan('lang_el_3m', 3, 9000, 12900),
  Plan('lang_el_1y', 12, 19900, 28500),
  Plan('lang_el_life', 0, 65000, 92900), // 2026-11-28 인상(전 49,000 · 69,900)
  Plan('all_1y', 12, 79000, 112900, bundle: true),
  Plan('all_life', 0, 329000, 469000, bundle: true),
];

/// 지금까지의 main() 초기화 전부(runApp 제외). 두 번 불러도 한 번만 돈다.
Future<void> embedInit({bool embedded = false}) => _init ??= _doInit(embedded);

Future<void> _doInit(bool embedded) async {
  WidgetsFlutterBinding.ensureInitialized();
  Embed.embedded = embedded;
  if (!embedded) await migrateStorage();
  await AppPrefs.load();
  Account.load(); // 저장된 로그인 표시 + 뒤에서 토큰 갱신(기다리지 않음)
  Purchase.configure(Embed.code, plans);
  WidgetsBinding.instance.addObserver(_PauseOnBackground()); // 앱이 뒤로 가면 소리·음성 인식 멈춤(외부 리뷰 12-13)
  Usage.init().ignore(); // 화면 열람 기록(환불 규정의 열람률) — 실패해도 앱에는 영향 없음
  final script = _refreshScript();
  await UiLang.init(); // 화면 언어(설명 언어) — 기기 안 것만 읽는다. 새 원고가 오면 _refreshScript 가 다시 읽는다
  _startupWork(script).then((v) => _startup.value = v); // 기다리지 않는다 — 첫 화면을 먼저 그린다(12-25)
}

/// 회화 원고 서버 판(2026-11-18 사용자 지시, 일본어앱과 같게) — 켤 때마다 무조건, 그림·음성 내려받기와 따로.
/// 바뀌었으면 읽어 둔 것을 버린다. 홈이 이미 열렸어도 회화 목록은 스스로 다시 읽는다.
Future<void> _refreshScript() async {
  try {
    if (!await ScriptSync.instance.refresh()) return;
    await UiLang.reload(); // 새 대사의 번역도 이번 실행부터
    Domains.clear();
    SenseCourse.clear(); // 언어감각 새 회차
    L0Data.clear();
    DialogueRepository.clearAll();
  } catch (e) {
    debugPrint('ScriptSync: $e');
  }
}

/// 시간이 걸리는 시작 일 — 시작 화면을 보이면서 둘을 함께 한다. 실패하거나 늦어도 앱은 열린다.
/// 돌려주는 값 = 내려받기 화면을 먼저 띄울지.
Future<bool> _startupWork(Future<void> script) async {
  // 그림(장면 컷·단어 그림)·회화 음성 기기 내려받기: 버전이 다르면 로딩 화면에서 받고 시작(사용자 지시 2026-11-04)
  Future<bool> art() async {
    try {
      final v = PlatformDispatcher.instance.views.first;
      final large = (v.physicalSize / v.devicePixelRatio).shortestSide >= 600; // 태블릿 = 큰 컷(1168)
      return await ContentSync.instance.init(large: large, region: AppPrefs.regionKey, female: AppPrefs.isFemale).timeout(const Duration(seconds: 8)); // 15→8초(외부 리뷰 12-13)
    } catch (_) {
      return false;
    }
  }

  final (_, syncFirst) = await (script.timeout(ScriptSync.startupWait, onTimeout: () {}), art()).wait;
  return syncFirst;
}

/// runApp 에 넘기는 위젯. onSwitchLanguage 가 있으면 프로필 설정 맨 위에 「다른 언어 배우기」.
Widget embedApp({VoidCallback? onSwitchLanguage}) {
  Embed.onSwitchLanguage = onSwitchLanguage;
  return TalkverseApp(startup: _startup);
}

/// 설계 문서 이름(init/app)으로도 부를 수 있게.
Future<void> init() => embedInit(embedded: true);
Widget app({VoidCallback? onSwitchLanguage}) => embedApp(onSwitchLanguage: onSwitchLanguage);

class TalkverseApp extends StatelessWidget {
  /// 켤 때 할 일의 결과(null = 하는 중 → 시작 화면, true = 내려받기 화면 먼저).
  final ValueListenable<bool?> startup;
  const TalkverseApp({super.key, required this.startup});

  @override
  Widget build(BuildContext context) {
    // 화면 언어가 바뀌면 앱을 처음(스플래시)부터 다시 그린다 — const 화면까지 새 언어로 나오게
    return ValueListenableBuilder<String>(
      valueListenable: UiLang.notifier,
      builder: (context, lang, _) => MaterialApp(
        key: ValueKey('app-$lang'),
        title: '그리스어 유니버스',
        scaffoldMessengerKey: AppPrefs.messengerKey,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        themeMode: ThemeMode.light,
        // 두 화면 기기(듀오) 가림 — 모든 화면 공통 여백(외부 리뷰 12-13)
        builder: (context, child) => DisplayFeatureInset(child: child ?? const SizedBox.shrink()),
        // 흐름: (처음이면 내려받기) → (처음이면 화면 언어) → 홈. 로그인은 프로필에서만(12-08)
        home: ValueListenableBuilder<bool?>(
          valueListenable: startup,
          builder: (_, sync, _) => switch (sync) {
            null => const StartingScreen(),
            true when !SyncScreen.passed => const SyncScreen(next: SplashScreen()),
            _ => const SplashScreen(),
          },
        ),
      ),
    );
  }
}

/// 켤 때 할 일을 하는 동안 바로 보이는 시작 화면 — 배우는 말 이름과 도는 표시만(번역할 글 없음).
class StartingScreen extends StatelessWidget {
  const StartingScreen({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: AppTheme.washed,
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Ελληνικά', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: AppTheme.ink)),
            SizedBox(height: 24),
            SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3, color: AppTheme.muted)),
          ]),
        ),
      );
}

/// 단독 앱만: 옛 저장 이름(접두 없음) → `vi_` 접두로 한 번 옮긴다(SharedPreferences 키·그림 폴더).
/// 학습자 이름·성별(learner_*)·로그인(보안 저장소 tv_*)은 언어 공통이라 그대로.
Future<void> migrateStorage() async {
  final p = await SharedPreferences.getInstance();
  if (p.getBool(pk('storage_migrated_v1')) ?? false) return;
  final keys = ['dialect', 'show_ko_reading_v2', 'last_episode', 'done_episodes', 'memorized_words', 'art_manifest_vi_v1', 'art_manifest_vi_at',
    'art_version_v1', 'art_scene_manifest_v1', 'art_audio_manifest_v1_south', 'art_audio_manifest_v1_north', 'iap_owned2', 'iap_owned', 'iap_pending'];
  for (final k in keys) {
    final v = p.get(k);
    if (v == null || p.containsKey(pk(k))) continue;
    switch (v) {
      case String s: await p.setString(pk(k), s);
      case bool b: await p.setBool(pk(k), b);
      case int i: await p.setInt(pk(k), i);
      case double d: await p.setDouble(pk(k), d);
      case List l: await p.setStringList(pk(k), l.cast<String>());
    }
    await p.remove(k);
  }
  try {
    final sup = (await getApplicationSupportDirectory()).path;
    final art = Directory('$sup/art'), artn = Directory('$sup/${pk('art')}');
    if (await art.exists() && !await artn.exists()) await art.rename(artn.path);
  } catch (e) {
    debugPrint('migrateStorage: $e');
  }
  await p.setBool(pk('storage_migrated_v1'), true);
}

/// 앱이 뒤로 갈 때 재생 중인 회화 음성·기기 음성·음성 인식을 멈춘다(외부 리뷰 12-13). 영상은 LessonVideo 가 스스로 멈춘다.
class _PauseOnBackground with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      DialogueAudio.instance.stop().ignore(); // 기기 음성(SpeechService)도 같이 멈춘다
      SttService.instance.stop().ignore();
    }
  }
}
