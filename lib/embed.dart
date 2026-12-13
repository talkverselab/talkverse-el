import 'services/usage.dart';
import 'core/display_feature_inset.dart';
import 'services/dialogue_audio.dart';
import 'services/stt_service.dart';
import 'dart:io';
import 'dart:ui' show PlatformDispatcher;

import 'screens/sense_course_screen.dart' show SenseCourse;
import 'screens/l0_course_screen.dart' show L0Data;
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
import 'screens/splash_screen.dart';
import 'screens/sync_screen.dart';
import 'services/content_sync.dart';
import 'services/script_sync.dart';

/// 임베드 약속(~/talkverse/talkverse-app/EMBED_GUIDE.md, 2026-11-09) — 단독 앱 main() 과 통합 앱이 같은 두 함수를 쓴다.
/// 통합 앱: `await embedInit(embedded: true); … embedApp(onSwitchLanguage: …)`. 단독: main.dart.
bool _syncFirst = false;
Future<void>? _init;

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
  // 회화 원고 서버 판(2026-11-18 사용자 지시, 일본어앱과 같게) — 켤 때마다 무조건, 그림·음성 내려받기 앞에서. 15초 넘으면 뒤에서 마저 받는다
  final script = ScriptSync.instance.refresh().then((changed) {
    if (changed) {
      DialogueRepository.clearAll();
      SenseCourse.clear(); // 언어감각 새 회차
      L0Data.clear();
    }
    return changed;
  });
  try {
    await script.timeout(ScriptSync.startupWait);
  } catch (_) {}
  await UiLang.init(); // 화면 언어(설명 언어) — 번역 묶음은 서버 원고로도 받는다
  // 그림(장면 컷·단어 그림)·회화 음성 기기 내려받기: 버전이 다르면 로딩 화면에서 받고 시작(사용자 지시 2026-11-04)
  final v = PlatformDispatcher.instance.views.first;
  final large = (v.physicalSize / v.devicePixelRatio).shortestSide >= 600; // 태블릿 = 큰 컷(1168)
  try {
    _syncFirst = await ContentSync.instance.init(large: large, region: AppPrefs.regionKey, female: AppPrefs.isFemale).timeout(const Duration(seconds: 8)); // 15→8초(외부 리뷰 12-13)
  } catch (_) {}
}

/// runApp 에 넘기는 위젯. onSwitchLanguage 가 있으면 프로필 설정 맨 위에 「다른 언어 배우기」.
Widget embedApp({VoidCallback? onSwitchLanguage}) {
  Embed.onSwitchLanguage = onSwitchLanguage;
  return TalkverseApp(syncFirst: _syncFirst);
}

/// 설계 문서 이름(init/app)으로도 부를 수 있게.
Future<void> init() => embedInit(embedded: true);
Widget app({VoidCallback? onSwitchLanguage}) => embedApp(onSwitchLanguage: onSwitchLanguage);

class TalkverseApp extends StatelessWidget {
  final bool syncFirst;
  const TalkverseApp({super.key, this.syncFirst = false});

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
        // 아랍어·페르시아어 화면은 오른쪽에서 왼쪽으로(12-13) — 대화상자·메뉴도 이 아래라 함께 바뀐다
        builder: (context, child) => Directionality(
          textDirection: UiLang.isRtl(lang) ? TextDirection.rtl : TextDirection.ltr,
          child: DisplayFeatureInset(child: child ?? const SizedBox.shrink()),
        ),
        // 흐름: (처음이면 내려받기) → (처음이면 화면 언어) → 홈. 로그인은 프로필에서만(12-08)
        home: syncFirst && !SyncScreen.passed ? const SyncScreen(next: SplashScreen()) : const SplashScreen(),
      ),
    );
  }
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
