import 'achievement_screen.dart';
import 'speaking_practice_screen.dart';
import 'package:flutter/material.dart';

import '../core/app_prefs.dart';
import '../core/pane.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../widgets/account_section.dart';
import '../widgets/dialect_toggle.dart';
import '../widgets/home_map.dart';
import '../widgets/self_addr.dart';
import '../widgets/dream_sky.dart';
import 'about_screen.dart';
import 'alphabet_screen.dart';
import 'dialect_select_screen.dart';
import 'dialogue_home_screen.dart';
import 'flashcard_screen.dart';
import 'keyboard_practice_screen.dart';
import 'l0_course_screen.dart';
import 'north_diff_screen.dart';
import 'scene_flashcard_screen.dart';
import 'sense_course_screen.dart';
import 'tone_drill_screen.dart';
import 'word_quiz_screen.dart';
import 'word_freq_screen.dart';
import 'appendix_screen.dart';
import '../core/embed_env.dart';

/// 메인 — 일본어앱(main_screen)과 같은 구조(사용자 지시 2026-11-25 「일본어 앱처럼 수정」).
/// 탭 4개: 배우기(정규과정·기초·커리큘럼·회화·단어) · 복습(문장 카드·퀴즈) · 탐색(동네 지도·단어·발음) · 설정 및 프로필.
/// 넓은 화면(isWide): 왼쪽 = 탭 레일 + 그 탭의 목록, 오른쪽 = 고른 화면(자기 Navigator). 폰: 하단 탭 + push.
/// 회화 편·카드 세션은 어느 쪽이든 openFull 로 전체 화면.
class HomeShellScreen extends StatefulWidget {
  const HomeShellScreen({super.key});

  @override
  State<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends State<HomeShellScreen> {
  int _tab = 0;
  final _pane = GlobalKey<NavigatorState>();

  static const _tabs = [
    (Icons.menu_book_outlined, Icons.menu_book, '배우기'),
    (Icons.style_outlined, Icons.style, '복습'),
    (Icons.explore_outlined, Icons.explore, '탐색'),
    (Icons.emoji_events_outlined, Icons.emoji_events, '달성률'),
    (Icons.person_outline, Icons.person, '설정 및 프로필'),
  ];

  @override
  void initState() {
    super.initState();
    AppPrefs.dialectNotifier.addListener(_onDialect);
  }

  @override
  void dispose() {
    AppPrefs.dialectNotifier.removeListener(_onDialect);
    super.dispose();
  }

  void _onDialect() {
    if (mounted) setState(() {});
  }

  Future<void> _reselectDialect() async {
    await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => const DialectSelectScreen(reselect: true),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final appBar = AppBar(
      backgroundColor: AppTheme.washed,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 언어 배지 — talkverse.uk 베트남어 카드색
          Container(
            width: 9,
            height: 9,
            decoration: const BoxDecoration(
              color: AppTheme.langVi,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          const Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                '베트남어 유니버스',
                style: TextStyle(
                  color: AppTheme.ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
            ),
          ),
        ],
      ),
      actions: const [
        Padding(
          padding: EdgeInsets.only(right: 14),
          child: Center(child: DialectToggle()),
        ),
      ],
    );
    final stack = IndexedStack(
      index: _tab,
      children: [
        Builder(builder: _learn),
        Builder(builder: _review),
        Builder(builder: _explore),
        const AchievementPane(),
        Builder(builder: _me),
      ],
    );
    // 폰(한 화면): 하단 탭 + 내용 전체 화면
    if (!isWide(context)) {
      return Scaffold(
        backgroundColor: AppTheme.washed,
        appBar: appBar,
        body: stack,
        bottomNavigationBar: NavigationBar(
          backgroundColor: AppTheme.paper,
          indicatorColor: AppTheme.green,
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: [
            for (final t in _tabs)
              NavigationDestination(
                icon: Icon(t.$1),
                selectedIcon: Icon(t.$2),
                label: t.$3,
              ),
          ],
        ),
      );
    }
    // 넓은 화면(아이패드·태블릿·폴드 펼침): 레일 + 왼쪽 칸(탭 목록) | 오른쪽 칸(연 화면)
    final w = MediaQuery.sizeOf(context).width;
    final left = (w * 0.34).clamp(300.0, 440.0);
    return Pane(
      navKey: _pane,
      child: NavigatorPopHandler(
        onPopWithResult: (_) => _pane.currentState?.maybePop(),
        child: Scaffold(
          backgroundColor: AppTheme.washed,
          appBar: appBar,
          body: Row(
            children: [
              NavigationRail(
                selectedIndex: _tab,
                onDestinationSelected: (i) => setState(() => _tab = i),
                labelType: w >= 900
                    ? NavigationRailLabelType.all
                    : NavigationRailLabelType.selected,
                backgroundColor: AppTheme.card,
                indicatorColor: AppTheme.green,
                selectedIconTheme: const IconThemeData(color: AppTheme.ink),
                unselectedIconTheme: const IconThemeData(color: AppTheme.muted),
                selectedLabelTextStyle: const TextStyle(
                  color: AppTheme.ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
                unselectedLabelTextStyle: const TextStyle(
                  color: AppTheme.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
                destinations: [
                  for (final t in _tabs)
                    NavigationRailDestination(
                      icon: Icon(t.$1),
                      selectedIcon: Icon(t.$2),
                      label: Text(t.$3),
                    ),
                ],
                trailing: Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Builder(
                        builder: (context) => InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () =>
                              openPane(context, (_) => const AboutScreen()),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  color: AppTheme.muted,
                                  size: 22,
                                ),
                                SizedBox(height: 4),
                                Text(
                                  '앱 소개',
                                  style: TextStyle(
                                    color: AppTheme.muted,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const VerticalDivider(
                width: 1,
                thickness: 1,
                color: AppTheme.line,
              ),
              SizedBox(width: left, child: stack),
              const VerticalDivider(
                width: 1,
                thickness: 1,
                color: AppTheme.line,
              ),
              Expanded(
                child: ClipRect(
                  child: Navigator(
                    key: _pane,
                    onGenerateInitialRoutes: (_, _) => [
                      MaterialPageRoute<void>(
                        builder: (_) => const _PanePlaceholder(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────────────────── 공통 조각 ─────────────────────────

  Widget _sec(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 16, 2, 8),
    child: Text(
      title,
      style: const TextStyle(
        color: AppTheme.muted,
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
      ),
    ),
  );

  /// 탭 안의 한 줄(카드) — 그림 칸 + 제목·부제 + 꺾쇠. 누르면 오른쪽 칸(넓은 화면) 또는 push.
  Widget _row(
    BuildContext context,
    String emoji,
    Color bg,
    String title,
    String sub,
    WidgetBuilder screen, {
    bool full = false,
    Key? key,
    String? ach, // 달성률 갈래 — 있으면 줄 오른쪽에 동그란 달성률
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Container(
      decoration: BoxDecoration(
        color: AppTheme.paper,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.line),
        boxShadow: AppTheme.shadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: key,
          borderRadius: BorderRadius.circular(12),
          onTap: () =>
              full ? openFull(context, screen) : openPane(context, screen),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(emoji, style: const TextStyle(fontSize: 20)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.ink,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.muted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                if (ach != null)
                  AchBuilder(builder: (context, s) => AchRing(s?.area(ach), size: 34))
                else
                  const Icon(
                    Icons.chevron_right,
                    color: AppTheme.muted,
                    size: 20,
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  EdgeInsets _pad(BuildContext context) =>
      EdgeInsets.fromLTRB(16, 8, 16, 24 + MediaQuery.paddingOf(context).bottom);

  // ───────────────────────── 배우기 ─────────────────────────

  Widget _learn(BuildContext context) {
    return Stack(
      children: [
        // 사이트 첫 화면처럼 위쪽만 파스텔 메시, 아래는 흰 바탕
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 260,
          child: DreamSky(child: SizedBox.expand()),
        ),
        ListView(
          padding: _pad(context),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(2, 6, 2, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Xin chào!',
                    style: TextStyle(
                      color: AppTheme.ink,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    '현지 또래가 진짜 쓰는 말로, 오늘의 5분',
                    style: TextStyle(
                      color: AppTheme.ink2,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            AchSummaryCard(onTap: () => setState(() => _tab = 3)),
            // 정규과정(사용자 2026-12-02): 언어감각 익히기 → L0~L4 를 차례로 → 절벽 단어
            _sec('정규과정'),
            _row(
              context,
              '🧠',
              AppTheme.sky,
              '언어감각 익히기',
              '매일 읽으세요',
              (_) => const SenseCourseScreen(),
              key: const ValueKey('home-sense'),
              ach: 'sense',
            ),
            _row(
              context,
              '🗣️',
              AppTheme.green,
              'L0 · 화자들이 가장 많이 쓰는 문장',
              '자주 쓰는 문장 · 상황별 묶음 · 누적 복습',
              (_) => const L0CourseScreen(),
              key: const ValueKey('home-l0'),
              ach: 'l0',
            ),
            for (final lv in DialogueLevel.all)
              _row(
                context,
                lv.emoji,
                AppTheme.green2,
                lv.title,
                lv.sub,
                (_) => DialogueLevelScreen(level: lv),
                key: ValueKey('home-${lv.code}'),
                ach: 'dlg_${lv.code}',
              ),
            _row(
              context,
              '⛰️',
              AppTheme.orange,
              '절벽 단어 L0~L4',
              '자주 쓰는 낱말 2,888개 · 20어 단원 · 그림 카드',
              (_) => const WordFreqScreen(),
              key: const ValueKey('home-cliff-words'),
              ach: 'cliff',
            ),
            _sec('기초'),
            _row(
              context,
              '🔤',
              AppTheme.blue,
              '글자와 발음',
              '문자와 성조부터',
              (_) => const AlphabetScreen(),
              ach: 'alpha',
            ),
            _row(
              context,
              '🎙️',
              AppTheme.purple,
              '성조연습',
              '성조 조합 · 낱말 2→3→4개 → 문장 · 따라 말하기',
              (_) => const ToneDrillHubScreen(),
              key: const ValueKey('home-tone-drill'),
              ach: 'tone',
            ),
            _row(
              context,
              '⌨️',
              AppTheme.green2,
              '키보드 연습',
              '성조 넣는 법 · L0 문장 따라 쓰기',
              (_) => const KeyboardPracticeScreen(),
              key: const ValueKey('home-keyboard'),
              ach: 'keyboard',
            ),
            _sec('말하기 시험'),
            _row(
              context,
              '🎤',
              AppTheme.blue,
              'OPI · OPIc',
              '실전연습(내 답안 만들기) · 주제별 낱말',
              (_) => const OpiScreen(),
              key: const ValueKey('home-opi'),
            ),
            _sec('부록'),
            _row(
              context,
              '📝',
              AppTheme.purple,
              '부록',
              '수능 베트남어 기본 어휘',
              (_) => const AppendixScreen(),
              key: const ValueKey('home-appendix'),
            ),
          ],
        ),
      ],
    );
  }

  // ───────────────────────── 복습 ─────────────────────────

  Widget _review(BuildContext context) => ListView(
    padding: _pad(context),
    children: [
      _sec('오늘의 한마디'),
      _hero(),
      _sec('복습'),
      _row(
        context,
        '🎙',
        AppTheme.green2,
        '문장 말하기',
        '학습한 회화를 뜻만 보고 말하기 · 10초·5초·3초',
        (_) => const SpeakingPracticeScreen(),
        full: true,
        key: const ValueKey('home-speaking'),
      ),
      _row(
        context,
        '📝',
        AppTheme.purple,
        '단어 퀴즈',
        '3단계 · 뜻·성조 4지선다 10문제',
        (_) => const WordQuizHome(),
      ),
      _row(
        context,
        '🗂️',
        AppTheme.pink,
        '문장 카드',
        '카페·칭찬·약속 문장 · 한글 보고 말하기',
        (_) => const SceneFlashcardScreen(),
        full: true,
      ),
    ],
  );

  // ───────────────────────── 탐색 ─────────────────────────

  Widget _explore(BuildContext context) => ListView(
    padding: _pad(context),
    children: [
      _sec('우리 동네'),
      _row(
        context,
        '🗺️',
        AppTheme.green2,
        '동네 지도',
        '장소를 누르면 그곳의 회화가 펼쳐져요',
        (_) => const _MapScreen(),
      ),
      _sec('단어'),
      _row(
        context,
        '⛰️',
        AppTheme.orange,
        '절벽 단어 L0~L4',
        '자주 쓰는 낱말 2,888개 · 20어 단원 · 그림 카드',
        (_) => const WordFreqScreen(),
      ),
      _sec('발음'),
      _row(
        context,
        '🔤',
        AppTheme.blue,
        '글자와 발음',
        '문자와 성조부터',
        (_) => const AlphabetScreen(),
      ),
      _row(
        context,
        '🧭',
        AppTheme.orange,
        AppPrefs.isSouth ? '북부 발음과의 차이' : '남부 발음과의 차이',
        '자주 쓰는 문장에서 남부·북부가 다르게 들리는 곳',
        (_) => const NorthDiffScreen(),
        key: const ValueKey('home-ns-diff'),
      ),
    ],
  );

  /// 히어로 카드 — 오늘의 학습(플래시카드) 진입.
  Widget _hero() {
    return GestureDetector(
      onTap: () => openFull(context, (_) => const FlashcardScreen()),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.rXl),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppTheme.green2, AppTheme.sky],
          ),
          boxShadow: AppTheme.shadow,
        ),
        child: Stack(
          children: [
            Positioned(
              right: -30,
              top: -50,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.35),
                ),
              ),
            ),
            const Positioned(
              right: 2,
              bottom: 0,
              child: Text('🗂️', style: TextStyle(fontSize: 46)),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'VOCAB · FLASHCARD',
                  style: AppTheme.monoLabel(
                    size: 10.5,
                    color: AppTheme.ink.withValues(alpha: 0.7),
                    spacing: 0.6,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  '오늘의 한마디',
                  style: TextStyle(
                    color: AppTheme.ink,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.7,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '자주 쓰는 한마디 299문장',
                  style: TextStyle(
                    color: AppTheme.ink.withValues(alpha: 0.78),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 17,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.ink,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    '▶ 이어서 학습',
                    style: TextStyle(
                      color: AppTheme.washed,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────────────── 설정 및 프로필 ─────────────────────────

  Widget _me(BuildContext context) => ListView(
    padding: _pad(context),
    children: [
      // 계정(Talkverse ID, 선택) · 평생 이용권 · 구매 복원
      const AccountSection(),
      const SizedBox(height: 4),
      // 「회화 속 나」(이름·성별) 줄은 뺐다(사용자 2026-12-03)
      _sec('설정'),
      if (Embed.onSwitchLanguage != null)
        _listRow(
          '🌐',
          AppTheme.green,
          '다른 언어 배우기',
          'Talkverse 언어 목록으로',
          onTap: Embed.onSwitchLanguage!,
        ),
      ValueListenableBuilder<String>(
        valueListenable: AppPrefs.selfAddr,
        builder: (context, _, _) => _listRow(
          '🙋',
          AppTheme.green2,
          '내 호칭',
          '${selfAddrLabel()} — 탭해서 변경',
          onTap: () => showSelfAddrDialog(context),
        ),
      ),
      _listRow(
        '🌏',
        AppTheme.blue,
        '방언 전환',
        '지금: ${AppPrefs.label} — 탭해서 변경',
        onTap: _reselectDialect,
      ),
      ValueListenableBuilder<bool>(
        valueListenable: AppPrefs.showRead,
        builder: (context, on, _) => _listRow(
          '🔤',
          AppTheme.purple,
          '한글 독음',
          on ? '표시 중 — 탭해서 끄기' : '꺼짐 — 탭해서 켜기',
          onTap: AppPrefs.toggleShowRead,
        ),
      ),
      _sec('정보'),
      _listRow(
        'ℹ️',
        AppTheme.green,
        '앱 소개',
        '절벽구간 — 단어를 나누는 기준',
        onTap: () => openPane(context, (_) => const AboutScreen()),
      ),
    ],
  );

  Widget _listRow(
    String emoji,
    Color iconBg,
    String title,
    String sub, {
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(15, 13, 15, 13),
          decoration: BoxDecoration(
            color: AppTheme.paper,
            borderRadius: BorderRadius.circular(AppTheme.rLg),
            border: Border.all(color: AppTheme.line),
            boxShadow: AppTheme.shadow,
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(emoji, style: const TextStyle(fontSize: 19)),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppTheme.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sub,
                      style: const TextStyle(
                        color: AppTheme.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 오른쪽 칸이 비어 있을 때.
class _PanePlaceholder extends StatelessWidget {
  const _PanePlaceholder();

  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: AppTheme.washed,
    body: Center(
      child: Text(
        '왼쪽에서 고르면 여기에 열립니다 · 회화 편·카드는 전체 화면',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppTheme.muted, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

/// 탐색 → 동네 지도(장소 핀 = 주제, Grok UX 시안 03). 홈에서 여기로 옮김.
class _MapScreen extends StatelessWidget {
  const _MapScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.washed,
    appBar: AppBar(
      backgroundColor: AppTheme.washed,
      foregroundColor: AppTheme.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      title: const Text(
        '동네 지도',
        style: TextStyle(
          color: AppTheme.ink,
          fontSize: 17,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: const [HomeMap()],
    ),
  );
}
