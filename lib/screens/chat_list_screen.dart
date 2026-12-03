import '../account/locks.dart';
import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/app_prefs.dart';
import '../core/theme.dart';
import '../data/models/dialogue.dart';
import '../data/repositories/dialogue_repository.dart';
import '../widgets/dialect_toggle.dart';
import '../widgets/dream_sky.dart';
import '../widgets/today_cut.dart';
import 'episode_screen.dart';

/// 다이얼로그 목록 — R1(기초회화 상황)·R2(챗 첫접촉) 공용. 탭하면 다이얼로그 시작.
class ChatListScreen extends StatefulWidget {
  final DialogueRepository? repository; // null=R2(챗) 기본
  final String title;
  final bool isBasics; // true=기초회화(표현 학습 라벨), false=챗(반전 라벨)
  const ChatListScreen({
    super.key,
    this.repository,
    this.title = '언어교류앱 채팅',
    this.isBasics = false,
  });

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  List<Dialogue> _all = [];
  bool _northMissing = false;

  DialogueRepository get _repo => widget.repository ?? DialogueRepository.r2;

  @override
  void initState() {
    super.initState();
    AppPrefs.dialectNotifier.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    AppPrefs.dialectNotifier.removeListener(_reload);
    super.dispose();
  }

  /// 방언을 바꾸면 그 방언의 회화 DB 를 다시 읽는다.
  void _reload() {
    _repo.load().then((v) {
      if (mounted) {
        setState(() {
          _all = v;
          _northMissing = !AppPrefs.isSouth && _repo.northMissing;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SizedBox.expand(
        child: DreamSky(
          child: SafeArea(
            child: Column(
              children: [
                _bar(),
                if (_northMissing)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 0, 20, 6),
                    child: Text('이 묶음은 남부판만 있어요.',
                        style: TextStyle(color: AppTheme.muted, fontSize: 12)),
                  ),
                Expanded(
                  child: _all.isEmpty
                      ? const SizedBox.shrink() // 심사 2.1: 빈 목록에 자리표시 문구를 두지 않는다
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                          itemCount: _all.length,
                          itemBuilder: (context, i) => _card(_all[i]),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bar() => Padding(
        padding: const EdgeInsets.fromLTRB(6, 4, 18, 4),
        child: Row(children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.ink),
          ),
          Text(widget.title,
              style: const TextStyle(
                  color: AppTheme.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4)),
          const Spacer(),
          const DialectToggle(),
        ]),
      );

  Widget _card(Dialogue d) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppTheme.paper,
        borderRadius: BorderRadius.circular(AppTheme.rLg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.rLg),
          // 편 화면 = 만화책 읽기형 리더(Grok UX 시안 01) — 전체 화면
          onTap: () => Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute<void>(
                  builder: (_) => EpisodeScreen(
                      dialogue: d,
                      repository: _repo,
                      emoji: TodayCut.emojiOf(_repo)))),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppTheme.purple,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('${d.id}',
                      style: const TextStyle(
                          color: AppTheme.ink,
                          fontSize: 18,
                          fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: AppTheme.ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 3),
                      Row(children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.pink,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(d.topic,
                              style: const TextStyle(
                                  color: AppTheme.ink,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700)),
                        ),
                        const SizedBox(width: 8),
                        Text(
                            widget.isBasics
                                ? '${d.lines.length}줄 · 표현 💬'
                                : '${d.lines.length}줄 · 반전 🎭',
                            style: const TextStyle(
                                color: AppTheme.muted, fontSize: 12)),
                      ]),
                    ],
                  ),
                ),
                Icon(Locks.repo(_repo) ? Icons.lock_rounded : Icons.chevron_right_rounded, color: AppTheme.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
