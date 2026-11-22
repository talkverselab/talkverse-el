import 'package:flutter/material.dart';

import '../core/app_prefs.dart';
import '../core/theme.dart';
import '../widgets/account_section.dart';
import '../widgets/dialect_toggle.dart';
import '../widgets/home_map.dart';
import '../widgets/learner_setup_dialog.dart';
import '../widgets/today_cut.dart';
import '../widgets/curriculum_card.dart';
import '../widgets/dream_sky.dart';
import '../data/repositories/dialogue_repository.dart';
import 'about_screen.dart';
import 'alphabet_screen.dart';
import 'chat_list_screen.dart';
import 'custom_script_screen.dart' show kCustomScriptLive, CustomScriptEntryCard;
import 'dialect_select_screen.dart';
import 'flashcard_screen.dart';
import 'function_word_screen.dart';
import 'particle_screen.dart';
import 'scene_flashcard_screen.dart';
import 'sense_course_screen.dart';
import 'word_quiz_screen.dart';
import 'word_freq_screen.dart';
import '../core/embed_env.dart';

/// 메인 셸 — daydream 종이톤 (en 프로토타입 이식).
/// 홈(기초·문법·회화·단어) · 회화(챗 목록 푸시) · 프로필 탭. 넓은 화면은 왼쪽 레일.
class HomeShellScreen extends StatefulWidget {
  const HomeShellScreen({super.key});

  @override
  State<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends State<HomeShellScreen> {
  int _tab = 0; // 0=홈, 1=프로필

  void _push(Widget screen) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
  }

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
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => const DialectSelectScreen(reselect: true)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 720;
    // 홈 상단 = talkverse.uk 파스텔 메시
    final body = DreamSky(
      child: SafeArea(
        bottom: false,
        child: _tab == 0 ? _home() : _me(),
      ),
    );
    return Scaffold(
      backgroundColor: AppTheme.washed,
      body: wide ? Row(children: [_rail(), Expanded(child: body)]) : body,
      bottomNavigationBar: wide ? null : _tabBar(),
    );
  }

  /// 넓은 화면(720↑) 왼쪽 레일. 맨 아래에 앱 소개.
  Widget _rail() {
    return NavigationRail(
      selectedIndex: _tab == 0 ? 0 : 2,
      labelType: NavigationRailLabelType.all,
      backgroundColor: AppTheme.paper,
      onDestinationSelected: (i) {
        if (i == 1) {
          _push(const ChatListScreen());
        } else {
          setState(() => _tab = i == 0 ? 0 : 1);
        }
      },
      destinations: const [
        NavigationRailDestination(icon: Text('🏠', style: TextStyle(fontSize: 20)), label: Text('홈')),
        NavigationRailDestination(icon: Text('💬', style: TextStyle(fontSize: 20)), label: Text('회화')),
        NavigationRailDestination(icon: Text('👤', style: TextStyle(fontSize: 20)), label: Text('프로필')),
      ],
      trailing: Expanded(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: TextButton.icon(
              onPressed: () => _push(const AboutScreen()),
              icon: const Icon(Icons.info_outline, size: 18, color: AppTheme.muted),
              label: const Text('앱 소개', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
            ),
          ),
        ),
      ),
    );
  }

  // ───────────────────────── 공통 조각 ─────────────────────────

  Widget _topBar(String title, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
      child: Row(
        children: [
          Container(
            width: 9,
            height: 9,
            // 언어 배지 — talkverse.uk 베트남어 카드색
            decoration: const BoxDecoration(
                color: AppTheme.langVi, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          Text(title,
              style: const TextStyle(
                  color: AppTheme.ink,
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.8)),
          const Spacer(),
          trailing ?? const DialectToggle(),
        ],
      ),
    );
  }

  Widget _sec(String title, String count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 22, 2, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(title.toUpperCase(),
              style: const TextStyle(
                  color: AppTheme.ink2,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3)),
          const Spacer(),
          Text(count, style: AppTheme.monoLabel(size: 11)),
        ],
      ),
    );
  }

  // ───────────────────────── 홈 탭 ─────────────────────────

  Widget _home() {
    return Column(
      children: [
        _topBar('베트남어 유니버스'),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              // 인사
              const Padding(
                padding: EdgeInsets.fromLTRB(2, 6, 2, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('현지 말투로,\n오늘의 5분.',
                        style: TextStyle(
                            color: AppTheme.ink,
                            fontSize: 27,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.9,
                            height: 1.18)),
                    SizedBox(height: 7),
                    Text('교과서 말고, 현지 또래가 진짜 쓰는 말로 배워요.',
                        style: TextStyle(
                            color: AppTheme.muted,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
              _sec('기초', 'basics'),
              _tileLg('🔤', AppTheme.blue, '알파벳·발음', '문자와 성조부터',
                  onTap: () => _push(const AlphabetScreen())),
              _sec('문법', 'grammar'),
              _tileLg('🧠', AppTheme.sky, '언어감각 익히기', '영상 → 대화 통째로 외우기 · 10급',
                  onTap: () => _push(const SenseCourseScreen())),
              const SizedBox(height: 12),
              _grid([
                _tile('✨', AppTheme.purple, '종결사', 'nhé·nha·đó… 말맛',
                    onTap: () => _push(const ParticleScreen())),
                _tile('🧩', AppTheme.green2, '기능어', 'được·cho·mà… 작은 단어들',
                    onTap: () => _push(const FunctionWordScreen())),
              ]),
              // 우리 동네 지도(Grok UX 시안 03 길거리 지도형) — 장소 핀 = 주제
              _sec('커리큘럼', 'curriculum'),
              const CurriculumCard(),
              _sec('회화', 'conversation'),
              // AI 회화 작성(맞춤 회화) — 작성기가 켜지고 사용자가 정할 때까지 숨김(CURRICULUM_SPEC §11)
              if (kCustomScriptLive) ...[const CustomScriptEntryCard(), const SizedBox(height: 14)],
              const HomeMap(),
              const SizedBox(height: 14),
              // 「오늘의 컷 / 이어서 읽기」(Grok UX 시안 01)
              const TodayCut(),
              const SizedBox(height: 14),
              _grid([
                _tile('💘', AppTheme.pink, '플러팅 팩', '클럽·카페·데이트 대화 10개',
                    onTap: () => _push(ChatListScreen(
                          repository: DialogueRepository.flirt,
                          title: '플러팅 팩',
                          isBasics: true,
                        ))),
                _tile('💬', AppTheme.green, '챗 대화', '데이팅앱 첫접촉 20세트',
                    onTap: () => _push(const ChatListScreen())),
              ]),
              const SizedBox(height: 12),
              _tileLg('🍸', AppTheme.pink, '카페·펍·클럽 회화',
                  '자주 쓰는 200문장 · 한글 보고 말하기',
                  onTap: () => _push(const SceneFlashcardScreen())),
              _sec('단어', 'words'),
              _tileLg('⛰️', AppTheme.orange, '절벽 단어',
                  'R1~R5 · 회화 빈도 2,000위 · 20어 단원',
                  onTap: () => _push(const WordFreqScreen())),
              const SizedBox(height: 12),
              _tileLg('📝', AppTheme.purple, '단어 퀴즈', '3단계 · 뜻·성조 4지선다 10문제',
                  onTap: () => _push(const WordQuizHome())),
              const SizedBox(height: 12),
              _hero(),
            ],
          ),
        ),
      ],
    );
  }

  /// 히어로 카드 — 오늘의 학습(플래시카드) 진입.
  Widget _hero() {
    return GestureDetector(
      onTap: () => _push(const FlashcardScreen()),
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
                Text('VOCAB · FLASHCARD',
                    style: AppTheme.monoLabel(
                        size: 10.5,
                        color: AppTheme.ink.withValues(alpha: 0.7),
                        spacing: 0.6)),
                const SizedBox(height: 8),
                const Text('오늘의 한마디',
                    style: TextStyle(
                        color: AppTheme.ink,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.7)),
                const SizedBox(height: 4),
                Text('299문장 · 기초부터 플러팅까지',
                    style: TextStyle(
                        color: AppTheme.ink.withValues(alpha: 0.78),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 16),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 17, vertical: 11),
                  decoration: BoxDecoration(
                    color: AppTheme.ink,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text('▶ 이어서 학습',
                      style: TextStyle(
                          color: AppTheme.washed,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _grid(List<Widget> tiles) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.42,
      children: tiles,
    );
  }

  Widget _tile(String emoji, Color iconBg, String title, String sub,
      {int? step, VoidCallback? onTap}) {
    return _pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 15, 14, 16),
        decoration: _cardDeco(),
        child: Stack(
          children: [
            if (step != null)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.6),
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: AppTheme.ink.withValues(alpha: 0.08)),
                  ),
                  child: Text('$step',
                      style: AppTheme.monoLabel(
                          size: 10, color: AppTheme.ink, spacing: 0)),
                ),
              ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _ic(emoji, iconBg),
                const Spacer(),
                Text(title,
                    style: const TextStyle(
                        color: AppTheme.ink,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3)),
                const SizedBox(height: 2),
                Text(sub,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppTheme.muted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        height: 1.35)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _tileLg(String emoji, Color iconBg, String title, String sub,
      {VoidCallback? onTap}) {
    return _pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        decoration: _cardDeco(),
        child: Row(
          children: [
            _ic(emoji, iconBg),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: AppTheme.ink,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3)),
                  const SizedBox(height: 2),
                  Text(sub,
                      style: const TextStyle(
                          color: AppTheme.muted,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          height: 1.35)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ic(String emoji, Color bg) {
    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: bg, borderRadius: BorderRadius.circular(12)),
      child: Text(emoji, style: const TextStyle(fontSize: 22)),
    );
  }

  BoxDecoration _cardDeco() {
    return BoxDecoration(
      color: AppTheme.card,
      borderRadius: BorderRadius.circular(AppTheme.rLg),
      border: Border.all(color: AppTheme.ink.withValues(alpha: 0.05)),
      boxShadow: AppTheme.shadow,
    );
  }

  Widget _pressable({VoidCallback? onTap, required Widget child}) {
    return GestureDetector(onTap: onTap, child: child);
  }

  // ───────────────────────── 프로필 탭 ─────────────────────────

  Widget _me() {
    return Column(
      children: [
        _topBar('프로필', trailing: const SizedBox(width: 38)),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              // 계정(Talkverse ID, 선택) · 평생 이용권 · 구매 복원
              const AccountSection(),
              const SizedBox(height: 4),
              const LearnerTile(), // 회화 속 이름·성별(2026-11-04)
              _sec('설정', 'settings'),
              if (Embed.onSwitchLanguage != null)
                _listRow('🌐', AppTheme.green, '다른 언어 배우기', 'Talkverse 언어 목록으로',
                    onTap: Embed.onSwitchLanguage!),
              _listRow('🌏', AppTheme.blue, '방언 전환',
                  '지금: ${AppPrefs.label} — 탭해서 변경',
                  onTap: _reselectDialect),
              ValueListenableBuilder<bool>(
                valueListenable: AppPrefs.showRead,
                builder: (context, on, _) => _listRow('🔤', AppTheme.purple, '한글 독음',
                    on ? '표시 중 — 탭해서 끄기' : '꺼짐 — 탭해서 켜기',
                    onTap: AppPrefs.toggleShowRead),
              ),
              _sec('정보', 'about'),
              _listRow('ℹ️', AppTheme.green, '앱 소개', '절벽구간 — 단어를 나누는 기준',
                  onTap: () => _push(const AboutScreen())),
            ],
          ),
        ),
      ],
    );
  }

  Widget _listRow(String emoji, Color iconBg, String title, String sub,
      {VoidCallback? onTap}) {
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
                    color: iconBg, borderRadius: BorderRadius.circular(11)),
                child: Text(emoji, style: const TextStyle(fontSize: 19)),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            color: AppTheme.ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(sub,
                        style: const TextStyle(
                            color: AppTheme.muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────────────────── 탭바 ─────────────────────────

  Widget _tabBar() {
    return Container(
      padding: EdgeInsets.only(
          top: 8,
          bottom: MediaQuery.of(context).padding.bottom + 10,
          left: 8,
          right: 8),
      decoration: const BoxDecoration(
        color: AppTheme.paper,
        border: Border(top: BorderSide(color: AppTheme.line)),
      ),
      child: Row(
        children: [
          _tabBtn('🏠', '홈', active: _tab == 0,
              onTap: () => setState(() => _tab = 0)),
          // en 프로토타입처럼 '회화' 탭은 화면 전환이 아니라 푸시.
          _tabBtn('💬', '회화', active: false,
              onTap: () => _push(const ChatListScreen())),
          _tabBtn('👤', '프로필', active: _tab == 1,
              onTap: () => setState(() => _tab = 1)),
        ],
      ),
    );
  }

  Widget _tabBtn(String emoji, String label,
      {required bool active, required VoidCallback onTap}) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji,
                style: TextStyle(
                    fontSize: 20,
                    color: active ? null : AppTheme.muted)),
            const SizedBox(height: 3),
            Text(label,
                style: TextStyle(
                    color: active ? AppTheme.accent : AppTheme.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
