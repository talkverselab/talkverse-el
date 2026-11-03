import 'package:flutter/material.dart';

import 'update_screen.dart';

import '../core/app_prefs.dart';
import '../core/theme.dart';
import '../widgets/account_section.dart';
import '../widgets/dialect_toggle.dart';
import '../widgets/home_map.dart';
import '../widgets/learner_setup_dialog.dart';
import '../widgets/today_cut.dart';
import '../widgets/dream_sky.dart';
import '../data/repositories/dialogue_repository.dart';
import 'alphabet_screen.dart';
import 'chat_list_screen.dart';
import 'dialect_select_screen.dart';
import 'flashcard_screen.dart';
import 'function_word_screen.dart';
import 'particle_screen.dart';
import 'scene_flashcard_screen.dart';

/// 메인 셸 — daydream 종이톤 (en 프로토타입 이식).
/// 홈(인사+히어로+기능 타일 그리드) · 회화(챗 목록 푸시) · 나(리듬+통계) 탭.
class HomeShellScreen extends StatefulWidget {
  const HomeShellScreen({super.key});

  @override
  State<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends State<HomeShellScreen> {
  int _tab = 0; // 0=홈, 1=나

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
    return Scaffold(
      backgroundColor: AppTheme.washed,
      // 홈 상단 = talkverse.uk 파스텔 메시
      body: DreamSky(
        child: SafeArea(
          bottom: false,
          child: _tab == 0 ? _home() : _me(),
        ),
      ),
      bottomNavigationBar: _tabBar(),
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
              const UpdateEntryTile(),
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
              // 우리 동네 지도(Grok UX 시안 03 길거리 지도형) — 장소 핀 = 주제
              _sec('우리 동네', '8 places'),
              const HomeMap(),
              const SizedBox(height: 14),
              // 「오늘의 컷 / 이어서 읽기」(Grok UX 시안 01)
              const TodayCut(),
              const SizedBox(height: 14),
              _hero(),
              _sec('학습 루프', '4 steps'),
              _grid([
                _tile('🗣️', AppTheme.orange, '기초 회화', '상황별 8줄 대화 10개',
                    step: 1,
                    onTap: () => _push(ChatListScreen(
                          repository: DialogueRepository.r1,
                          title: '기초 회화',
                          isBasics: true,
                        ))),
                _tile('🃏', AppTheme.sky, '표현 암기', '첫인사·칭찬·질문·데이트 카드',
                    step: 2, onTap: () => _push(const FlashcardScreen())),
                _tile('💘', AppTheme.pink, '플러팅 팩', '클럽·카페·데이트 대화 10개',
                    step: 3,
                    onTap: () => _push(ChatListScreen(
                          repository: DialogueRepository.flirt,
                          title: '플러팅 팩',
                          isBasics: true,
                        ))),
                _tile('💬', AppTheme.green, '챗 대화', '데이팅앱 첫접촉 20세트',
                    step: 4, onTap: () => _push(const ChatListScreen())),
              ]),
              const SizedBox(height: 12),
              _tileLg('🍸', AppTheme.pink, '카페·펍·클럽 회화',
                  '자주 쓰는 200문장 · 한글 보고 말하기',
                  onTap: () => _push(const SceneFlashcardScreen())),
              _sec('기초 다지기', 'basics'),
              _grid([
                _tile('🔤', AppTheme.blue, '알파벳·발음', '문자와 성조부터',
                    onTap: () => _push(const AlphabetScreen())),
                _tile('✨', AppTheme.purple, '종결사', 'nhé·nha·đó… 말맛',
                    onTap: () => _push(const ParticleScreen())),
              ]),
              const SizedBox(height: 12),
              _tileLg('🧩', AppTheme.green2, '기능어',
                  'được·cho·mà… 문장을 움직이는 작은 단어들',
                  onTap: () => _push(const FunctionWordScreen())),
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

  // ───────────────────────── 나 탭 ─────────────────────────

  Widget _me() {
    return Column(
      children: [
        _topBar('나의 리듬',
            trailing: const SizedBox(width: 38)),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              // 계정(Talkverse ID, 선택) · 평생 이용권 · 구매 복원
              const AccountSection(),
              const SizedBox(height: 4),
              const LearnerTile(), // 회화 속 이름·성별(2026-11-04)
              const SizedBox(height: 12),
              // 리듬 카드
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppTheme.rXl),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppTheme.orange, AppTheme.pink],
                  ),
                  boxShadow: AppTheme.shadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('🔥 매일 5분, 좁게 반복',
                        style: TextStyle(
                            color: AppTheme.ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3)),
                    const SizedBox(height: 4),
                    const Text('같은 문장을 좁게 반복할수록 입에 붙어요.\n암기가 아니라 익숙해지기예요.',
                        style: TextStyle(
                            color: AppTheme.ink2,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            height: 1.5)),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 46,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (final h in [1.0, 1.0, 1.0, 0.6, 0.3, 0.45, 0.2])
                            Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 3),
                                child: FractionallySizedBox(
                                  heightFactor: h,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: h == 1.0
                                          ? AppTheme.ink
                                          : AppTheme.ink
                                              .withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // 통계
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 2.1,
                children: [
                  _stat('3', '연속 학습일'),
                  _stat('299', '회화 문장'),
                  _stat('20', '챗 대화 세트'),
                  _stat(AppPrefs.label, '방언'),
                ],
              ),
              _sec('두 축', 'method'),
              _listRow('🗣️', AppTheme.green, '호칭 · 관계',
                  'anh·em·chị — 누가 말하냐가 문장을 바꿔요'),
              _listRow('🎵', AppTheme.purple, '성조 · 발음',
                  '남부 5성 — 음이 곧 의미예요'),
              const SizedBox(height: 4),
              _listRow('🌏', AppTheme.blue, '방언 전환',
                  '지금: ${AppPrefs.label} — 탭해서 변경',
                  onTap: _reselectDialect),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stat(String n, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.paper,
        borderRadius: BorderRadius.circular(AppTheme.rLg),
        border: Border.all(color: AppTheme.line),
        boxShadow: AppTheme.shadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(n,
              style: const TextStyle(
                  color: AppTheme.ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1)),
          const SizedBox(height: 1),
          Text(label,
              style: const TextStyle(
                  color: AppTheme.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
        ],
      ),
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
          _tabBtn('🔥', '나', active: _tab == 1,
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
