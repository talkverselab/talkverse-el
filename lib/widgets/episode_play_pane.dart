import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/app_prefs.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../data/models/dialogue.dart';
import '../services/art_service.dart';
import '../services/dialogue_audio.dart';
import '../services/content_sync.dart';
import 'learner_setup_dialog.dart';
import 'lemma_chips.dart';
import 'tone_text.dart';

/// 편 화면 = 「모든 문장 듣기」 리더 — Grok UX 시안 01 「만화책 읽기형」 베트남어판(사용자 확정 2026-11-02,
/// `data/review/uxui/sian_01.md`). 일본어앱 `episode_play_pane.dart` 를 베트남어 모델(sp·vi·ko·read)에 맞춰 옮김.
///
/// 넓은 칸(900 이상): 왼쪽 대화 스크립트(번호·화자 점·베트남어·한글 독음·한국어·🔊) + 오른쪽 큰 장면 컷 + 현재 문장 캡션(레마 칩).
/// 컷 위에 말풍선을 얹지 않는다 — 문장은 아래 캡션이 보여 준다(2026-11-04 사용자 지시, 그림을 덮지 않음).
/// 좁은 칸·폰: 컷 위(약 44%) · 스크립트 아래. 하단 고정 컨트롤 = ▶ · 진행 슬라이더 · 속도 · 자막 칩(베트남어 고정/독음/한국어).
/// 컷 전환 400ms 페이드. 장면 그림은 아직 없음(장면 카드로 대신) — 들어오면 [SceneCut] 에 URL 을 붙인다.
/// 음성·독음은 방언별(AppPrefs.dialect) — 위 「남부 | 북부」 버튼으로 바꾸면 그 방언 mp3 로 읽는다.
class EpisodePlayPane extends StatefulWidget {
  final Dialogue dialogue;
  final String emoji; // 장면 카드용(목록 종류별)
  final bool autoPlay;
  final VoidCallback? onDone; // 끝까지 들었을 때(지도 완주 표시)
  final VoidCallback? onSpeak; // 끝 화면의 「문장 말하기로 복습」
  const EpisodePlayPane({super.key, required this.dialogue, this.emoji = '💬', this.autoPlay = false, this.onDone, this.onSpeak});

  @override
  State<EpisodePlayPane> createState() => _EpisodePlayPaneState();
}

class _EpisodePlayPaneState extends State<EpisodePlayPane> {
  int _i = 0;
  bool _playing = false;
  double _rate = 1.0; // 0.75 / 1.0 / 1.25
  bool _showKo = true;
  int _session = 0; // 재생 루프 세대(중단 판별)
  bool _done = false; // 완주 연출
  bool _hasArt = false; // 이 편에 장면 그림이 있는가 — 없으면 좁은 화면에서 빈 그림 판을 그리지 않는다
  late final List<GlobalKey> _keys = List.generate(widget.dialogue.lines.length, (_) => GlobalKey());

  Dialogue get d => widget.dialogue;
  DialogueLine get line => d.lines[_i];
  bool get _showRead => AppPrefs.showRead.value;

  @override
  void initState() {
    super.initState();
    AppPrefs.showRead.addListener(_rebuild);
    AppPrefs.learnerName.addListener(_rebuild);
    AppPrefs.learnerGender.addListener(_rebuild);
    ArtService.instance.sceneCut(widget.dialogue.ref, 1, total: d.lines.length, large: true).then((u) {
      if (mounted && u != null) setState(() => _hasArt = true);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      // 대사에 {name} 자리가 있는데 이름이 없으면 먼저 묻는다(앱 켠 뒤 한 번, 2026-11-04)
      await ensureLearnerName(context, needed: d.lines.any((l) => l.hasName));
      if (widget.autoPlay && mounted) _play();
    });
  }

  @override
  void dispose() {
    _session++;
    AppPrefs.showRead.removeListener(_rebuild);
    AppPrefs.learnerName.removeListener(_rebuild);
    AppPrefs.learnerGender.removeListener(_rebuild);
    DialogueAudio.instance.stop();
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  Future<void> _play() async {
    final my = ++_session;
    setState(() => _playing = true);
    while (mounted && my == _session && _i < d.lines.length) {
      final l = d.lines[_i];
      _scrollTo(_i);
      await speakLine(l, rate: _rate);
      if (!mounted || my != _session) return;
      await Future.delayed(Duration(milliseconds: (650 / _rate).round())); // 턴 사이 숨
      if (!mounted || my != _session) return;
      if (_i >= d.lines.length - 1) {
        setState(() => _done = true); // 끝까지 들었다 → 짧은 완주 연출(폭죽 없음)
        widget.onDone?.call();
        break;
      }
      setState(() => _i++);
    }
    if (mounted && my == _session) setState(() => _playing = false);
  }

  void _pause() {
    _session++;
    DialogueAudio.instance.stop();
    setState(() => _playing = false);
  }

  void _goto(int n, {bool play = false}) {
    n = n.clamp(0, d.lines.length - 1);
    _session++;
    DialogueAudio.instance.stop();
    setState(() {
      _i = n;
      _playing = false;
      _done = false;
    });
    _scrollTo(n);
    if (play) _play();
  }

  void _speakOne(DialogueLine l) {
    _session++;
    setState(() => _playing = false);
    speakLine(l, rate: _rate);
  }

  void _scrollTo(int i) {
    final ctx = _keys[i].currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 300), curve: Curves.easeOut, alignment: 0.3);
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final script = _Script(d: d, current: _i, keys: _keys, showRead: _showRead, showKo: _showKo, onTap: (i) => _goto(i, play: true), onSpeak: _speakOne);
    final cut = _CutPanel(d: d, line: line, index: _i, emoji: widget.emoji, showRead: _showRead, showKo: _showKo, onSpeak: () => _speakOne(line), art: _hasArt || isWide(context));
    final controls = _ControlBar(
      playing: _playing,
      index: _i,
      total: d.lines.length,
      rate: _rate,
      showRead: _showRead,
      showKo: _showKo,
      onPlay: _playing ? _pause : () => _done ? _goto(0, play: true) : _play(),
      onSeek: (v) => _goto(v),
      onRate: () => setState(() => _rate = _rate >= 1.25 ? 0.75 : (_rate + 0.25)),
      onRead: AppPrefs.toggleShowRead,
      onKo: () => setState(() => _showKo = !_showKo),
    );
    return LayoutBuilder(builder: (context, c) {
      final sideBySide = wide && c.maxWidth >= 900;
      final body = Column(children: [
        Expanded(
          child: sideBySide
              ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(flex: 4, child: script),
                  const VerticalDivider(width: 1, color: AppTheme.line),
                  Expanded(flex: 6, child: cut),
                ])
              : Column(children: [
                  if (_hasArt) SizedBox(height: (c.maxHeight * 0.44).clamp(240, 520), child: cut) else cut,
                  const Divider(height: 1, color: AppTheme.line),
                  Expanded(child: script),
                ]),
        ),
        controls,
      ]);
      if (!_done) return body;
      return Stack(fit: StackFit.expand, children: [
        body,
        _DoneOverlay(d: d, onReplay: () => _goto(0, play: true), onClose: () => setState(() => _done = false), onSpeak: widget.onSpeak),
      ]);
    });
  }
}

/// 왼쪽 「대화 스크립트」 목록.
class _Script extends StatelessWidget {
  final Dialogue d;
  final int current;
  final List<GlobalKey> keys;
  final bool showRead, showKo;
  final void Function(int) onTap;
  final void Function(DialogueLine) onSpeak;
  const _Script({required this.d, required this.current, required this.keys, required this.showRead, required this.showKo, required this.onTap, required this.onSpeak});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
        child: Row(children: [
          const Icon(Icons.volume_up_outlined, size: 16, color: AppTheme.ink),
          const SizedBox(width: 6),
          const Text('대화 스크립트', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.ink)),
          const Spacer(),
          Text('${d.lines.length}줄 · ${AppPrefs.label}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.muted)),
        ]),
      ),
      Expanded(
        child: ListView.builder(
          padding: EdgeInsets.fromLTRB(12, 4, 12, 12 + bottomInset(context)),
          itemCount: d.lines.length,
          itemBuilder: (context, i) {
            final l = d.lines[i];
            final on = i == current;
            return Padding(
              key: keys[i],
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: InkWell(
                onTap: () => onTap(i),
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.fromLTRB(10, 9, 4, 9),
                  decoration: BoxDecoration(
                    color: on ? AppTheme.langVi.withValues(alpha: 0.08) : AppTheme.paper,
                    border: Border.all(color: on ? AppTheme.langVi : AppTheme.line, width: on ? 1.6 : 1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${i + 1}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: on ? AppTheme.langVi : AppTheme.muted, height: 1.5)),
                    const SizedBox(width: 8),
                    _SpeakerDot(me: l.isA),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        ToneText(text: l.viShow, lemmas: l.lemmas, style: TextStyle(fontSize: on ? 16.5 : 15, fontWeight: FontWeight.w800, color: AppTheme.ink, height: 1.35)),
                        if (showRead && l.read.isNotEmpty) Text(l.readText, style: const TextStyle(fontSize: 11.5, color: AppTheme.muted)),
                        if (showKo) Text(l.koText, style: const TextStyle(fontSize: 12.5, color: AppTheme.ink2, height: 1.35)),
                      ]),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => onSpeak(l),
                      icon: Icon(Icons.volume_up_outlined, size: 18, color: on ? AppTheme.langVi : AppTheme.ink),
                    ),
                  ]),
                ),
              ),
            );
          },
        ),
      ),
    ]);
  }
}

class _SpeakerDot extends StatelessWidget {
  final bool me;
  const _SpeakerDot({required this.me});
  @override
  Widget build(BuildContext context) => Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, color: me ? AppTheme.accent : AppTheme.ink),
        child: Text(me ? 'A' : 'B', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.white)),
      );
}

/// 오른쪽(또는 위) 장면 컷 + 캡션.
class _CutPanel extends StatelessWidget {
  final Dialogue d;
  final DialogueLine line;
  final int index;
  final String emoji;
  final bool showRead, showKo;
  final VoidCallback onSpeak;
  final bool art;
  const _CutPanel({required this.d, required this.line, required this.index, required this.emoji, required this.showRead, required this.showKo, required this.onSpeak, this.art = true});

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(wide ? 16 : 12, 10, wide ? 16 : 12, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: art ? MainAxisSize.max : MainAxisSize.min, children: [
        if (wide)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              const Icon(Icons.image_outlined, size: 16, color: AppTheme.ink),
              const SizedBox(width: 6),
              const Text('회화 장면', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.ink)),
              const Spacer(),
              Text(d.topic, style: const TextStyle(fontSize: 11, color: AppTheme.muted, fontWeight: FontWeight.w700)),
            ]),
          ),
        if (art) ...[
          Expanded(child: SceneCut(dialogue: d, line: line, index: index, emoji: emoji)), // 문장은 아래 캡션에(그림을 덮지 않음)
          const SizedBox(height: 10),
        ],
        _Caption(line: line, showRead: showRead, showKo: showKo, onSpeak: onSpeak),
      ]),
    );
  }
}

/// 현재 문장 캡션(성조 글자를 누르면 성조 팝업).
class _Caption extends StatelessWidget {
  final DialogueLine line;
  final bool showRead, showKo;
  final VoidCallback onSpeak;
  const _Caption({required this.line, required this.showRead, required this.showKo, required this.onSpeak});

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: Container(
        key: ValueKey(line.vi),
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(16, wide ? 12 : 10, 8, wide ? 12 : 10),
        decoration: BoxDecoration(color: AppTheme.paper, border: Border.all(color: AppTheme.langVi, width: 1.3), borderRadius: BorderRadius.circular(14)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ToneText(text: line.viShow, lemmas: line.lemmas, style: TextStyle(fontSize: wide ? 20 : 17, fontWeight: FontWeight.w800, color: AppTheme.ink, height: 1.35)),
              if (showRead && line.read.isNotEmpty) Text(line.readText, style: const TextStyle(fontSize: 12.5, color: AppTheme.muted)),
              if (showKo) Padding(padding: const EdgeInsets.only(top: 2), child: Text(line.koText, style: const TextStyle(fontSize: 13.5, color: AppTheme.ink2, height: 1.35))),
              // 문장 내용어 → 단어장(2026-11-04)
              if (line.lemmas.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: LemmaChips(line: line, compact: !wide)),
            ]),
          ),
          IconButton(onPressed: onSpeak, icon: const Icon(Icons.volume_up, color: AppTheme.langVi, size: 26)),
        ]),
      ),
    );
  }
}

/// 하단 고정 컨트롤: ▶ 재생 · 진행 슬라이더 · 속도 · 자막 칩.
class _ControlBar extends StatelessWidget {
  final bool playing, showRead, showKo;
  final int index, total;
  final double rate;
  final VoidCallback onPlay, onRate, onRead, onKo;
  final ValueChanged<int> onSeek;
  const _ControlBar({required this.playing, required this.index, required this.total, required this.rate, required this.showRead, required this.showKo, required this.onPlay, required this.onSeek, required this.onRate, required this.onRead, required this.onKo});

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    Widget chip(String t, bool on, VoidCallback? tap, {bool fixed = false}) => Padding(
          padding: const EdgeInsets.only(left: 6),
          child: InkWell(
            onTap: tap,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: fixed ? AppTheme.accent : (on ? AppTheme.accent.withValues(alpha: 0.10) : Colors.transparent),
                border: Border.all(color: fixed || on ? AppTheme.accent : AppTheme.line),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(t, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: fixed ? Colors.white : (on ? AppTheme.accent : AppTheme.muted))),
            ),
          ),
        );
    final rateLabel = '${rate.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '')}x';
    // 원 + 글자 전체가 눌리게(글자만 눌러도 재생)
    final playBtn = InkWell(
      onTap: onPlay,
      borderRadius: BorderRadius.circular(26),
      child: Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(shape: BoxShape.circle, color: playing ? AppTheme.langVi : AppTheme.paper, border: Border.all(color: AppTheme.langVi, width: 1.6)),
            child: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded, color: playing ? Colors.white : AppTheme.langVi, size: 28),
          ),
          const SizedBox(width: 8),
          Text(playing ? '일시정지' : '재생', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.ink)),
        ]),
      ),
    );
    final slider = SliderTheme(
      data: SliderTheme.of(context).copyWith(trackHeight: 4, thumbColor: AppTheme.langVi, activeTrackColor: AppTheme.langVi, inactiveTrackColor: AppTheme.line, overlayShape: SliderComponentShape.noOverlay, thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7)),
      child: Slider(value: index.toDouble(), min: 0, max: (total - 1).clamp(1, 999).toDouble(), divisions: total > 1 ? total - 1 : 1, onChanged: (v) => onSeek(v.round())),
    );
    final subs = Row(mainAxisSize: MainAxisSize.min, children: [
      const Text('자막', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.ink)),
      const SizedBox(width: 4),
      chip('그리스어', true, null, fixed: true),
      chip('독음', showRead, onRead),
      chip('한국어', showKo, onKo),
      const SizedBox(width: 8),
      ValueListenableBuilder<bool>(
        valueListenable: AppPrefs.showCum,
        builder: (context, on, _) => InkWell(
          key: const ValueKey('cum-words'),
          borderRadius: BorderRadius.circular(999),
          onTap: AppPrefs.toggleShowCum,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: on ? const Color(0xFFFFF3C4) : AppTheme.paper,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: on ? const Color(0xFFF5B800) : AppTheme.line, width: on ? 1.6 : 1),
            ),
            child: Text('누적 단어 포함', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: on ? AppTheme.ink : AppTheme.muted)),
          ),
        ),
      ),
    ]);
    final speed = Row(mainAxisSize: MainAxisSize.min, children: [
      const Text('속도', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.ink)),
      chip(rateLabel, true, onRate),
    ]);
    final pos = Text('${index + 1}/$total', style: const TextStyle(fontSize: 11, color: AppTheme.muted));
    return LayoutBuilder(
      builder: (context, c) => Container(
        padding: EdgeInsets.fromLTRB(16, 8, 12, 8 + bottomInset(context)),
        decoration: const BoxDecoration(color: AppTheme.paper, border: Border(top: BorderSide(color: AppTheme.line))),
        child: wide && c.maxWidth >= 900
            ? Row(children: [playBtn, const SizedBox(width: 10), Expanded(child: slider), pos, const SizedBox(width: 12), speed, const SizedBox(width: 10), subs])
            : Column(mainAxisSize: MainAxisSize.min, children: [
                Row(children: [playBtn, const SizedBox(width: 6), Expanded(child: slider), pos]),
                SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [speed, const SizedBox(width: 8), subs])),
              ]),
      ),
    );
  }
}

/// 장면 컷: ① 장면 그림(uk `/art/vi/scene`, 대사를 컷 수로 고르게 나눔 — 아직 없음) → ② 이 줄 단어의 그림(공용 그림 DB) → ③ 장면 카드.
/// 둥근 틀, 컷 전환 400ms 페이드. `bubble` 이면 현재 대사를 그림 **아래 띠**(화자 이름표 + 한 줄)로 — 그림을 덮지 않는다(2026-11-04 사용자 지시).
class SceneCut extends StatelessWidget {
  final Dialogue dialogue;
  final DialogueLine line;
  final int index;
  final String emoji;
  final bool bubble;
  final String? artUrl;
  const SceneCut({super.key, required this.dialogue, required this.line, required this.index, this.emoji = '💬', this.bubble = false, this.artUrl});

  Future<_ArtPick?> _pick() async {
    if (artUrl != null) return _ArtPick(artUrl!, null);
    final scene = await ArtService.instance.sceneCut(dialogue.ref, index + 1, total: dialogue.lines.length, large: true);
    if (scene != null) return _ArtPick(scene, null);
    final w = await ArtService.instance.urlInText(line.vi);
    if (w != null) return _ArtPick(w.value, w.key);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final me = line.isA;
    return FutureBuilder<_ArtPick?>(
      key: ValueKey('${dialogue.id}:$index'),
      future: _pick(),
      builder: (context, snap) {
        final p = snap.data;
        final pic = Stack(fit: StackFit.expand, children: [
          if (p == null)
            _SceneCard(dialogue: dialogue, line: line, index: index, emoji: emoji)
          else
            Image(image: artProvider(p.url), fit: p.word == null ? BoxFit.cover : BoxFit.contain, errorBuilder: (_, _, _) => _SceneCard(dialogue: dialogue, line: line, index: index, emoji: emoji)),
          if (p?.word != null)
            Positioned(
              left: 10,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: AppTheme.paper.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)),
                child: Text(p!.word!, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.ink)),
              ),
            ),
        ]);
        return LayoutBuilder(
          builder: (context, c) => AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: Container(
              key: ValueKey('$index:${p?.url}'),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(color: AppTheme.card, border: Border.all(color: AppTheme.line), borderRadius: BorderRadius.circular(18)),
              child: bubble
                  ? Column(children: [
                      Expanded(child: pic),
                      _LineStrip(speaker: me ? 'A · 나' : 'B', me: me, text: line.viShow, small: c.maxHeight < 220),
                    ])
                  : pic,
            ),
          ),
        );
      },
    );
  }
}

class _ArtPick {
  final String url;
  final String? word;
  const _ArtPick(this.url, this.word);
}

/// 그림 아래 대사 띠 — 화자 이름표(학습자 = 포인트색) + 한 줄. 그림을 덮지 않는다(2026-11-04).
class _LineStrip extends StatelessWidget {
  final String speaker;
  final bool me;
  final String text;
  final bool small;
  const _LineStrip({required this.speaker, required this.me, required this.text, this.small = false});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(12, small ? 6 : 8, 12, small ? 6 : 8),
        decoration: const BoxDecoration(color: AppTheme.paper, border: Border(top: BorderSide(color: AppTheme.line))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            margin: const EdgeInsets.only(top: 3, right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(color: me ? AppTheme.accent : AppTheme.ink, borderRadius: BorderRadius.circular(8)),
            child: Text(speaker, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Colors.white)),
          ),
          Expanded(child: Text(text, maxLines: small ? 2 : 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: small ? 12.5 : 15, fontWeight: FontWeight.w800, color: AppTheme.ink, height: 1.35))),
        ]),
      );
}

/// 그림이 없을 때의 장면 카드(이모지 + 제목·주제 + 화자). 파스텔 그라데이션(점토 톤 배경색).
class _SceneCard extends StatelessWidget {
  final Dialogue dialogue;
  final DialogueLine line;
  final int index;
  final String emoji;
  const _SceneCard({required this.dialogue, required this.line, required this.index, required this.emoji});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final small = c.maxHeight < 220;
      // A·B 한 쌍당 1컷 — 쌍이 바뀔 때마다 배경색이 바뀌어 컷이 넘어가는 느낌
      const pairs = [
        [AppTheme.pink, AppTheme.purple],
        [AppTheme.sky, AppTheme.green2],
        [AppTheme.orange, AppTheme.pink],
        [AppTheme.purple, AppTheme.sky],
      ];
      final g = pairs[(index ~/ 2) % pairs.length];
      return Container(
        decoration: BoxDecoration(gradient: LinearGradient(colors: g, begin: Alignment.topLeft, end: Alignment.bottomRight)),
        padding: EdgeInsets.fromLTRB(14, small ? 44 : 18, 14, 10),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(emoji, style: TextStyle(fontSize: small ? 34 : 56)))),
          SizedBox(height: small ? 4 : 10),
          Flexible(child: Text(dialogue.title, textAlign: TextAlign.center, maxLines: small ? 2 : 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: small ? 11 : 13, color: AppTheme.ink2, height: 1.4))),
          if (!small) ...[
            const SizedBox(height: 6),
            Text(line.isA ? 'A · anh' : 'B · em', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.accentInk)),
          ],
        ]),
      );
    });
  }
}

/// 편 끝 — 0.8초 짧은 연출(확대 1.05 + 초록 오버레이, 폭죽 없음) 뒤 완주 카드. 반전(R2 twist)·핵심 표현(R1 targets)을 보여 준다.
class _DoneOverlay extends StatefulWidget {
  final Dialogue d;
  final VoidCallback onReplay, onClose;
  final VoidCallback? onSpeak;
  const _DoneOverlay({required this.d, required this.onReplay, required this.onClose, this.onSpeak});
  @override
  State<_DoneOverlay> createState() => _DoneOverlayState();
}

class _DoneOverlayState extends State<_DoneOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Container(
        color: AppTheme.ink.withValues(alpha: 0.35 * _c.value),
        alignment: Alignment.center,
        child: Transform.scale(
          scale: 0.95 + 0.05 * Curves.easeOut.transform(_c.value),
          child: Opacity(
            opacity: _c.value,
            child: Container(
              margin: const EdgeInsets.all(24),
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 14),
              decoration: BoxDecoration(color: AppTheme.paper, borderRadius: BorderRadius.circular(AppTheme.rXl), border: Border.all(color: AppTheme.langVi, width: 1.5)),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [
                  Icon(Icons.check_circle_rounded, color: AppTheme.langVi, size: 26),
                  SizedBox(width: 8),
                  Text('편 완주', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppTheme.ink)),
                ]),
                const SizedBox(height: 6),
                Text(d.title, style: const TextStyle(fontSize: 14, color: AppTheme.ink2)),
                if (d.twist.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text('🎭 반전', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.accent)),
                  Text(d.twist, style: const TextStyle(fontSize: 14, color: AppTheme.ink, height: 1.4)),
                ],
                if (d.targets.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text('💬 이 편의 핵심 표현', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.accent)),
                  const SizedBox(height: 4),
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final t in d.targets)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppTheme.line)),
                        child: Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.ink)),
                      ),
                  ]),
                ],
                const SizedBox(height: 12),
                if (widget.onSpeak != null)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const ValueKey('done-speak'),
                      onPressed: widget.onSpeak,
                      icon: const Icon(Icons.mic, size: 18),
                      label: const Text('플래시카드 → 문장 말하기로 복습'),
                    ),
                  ),
                const SizedBox(height: 4),
                Row(children: [
                  TextButton.icon(onPressed: widget.onReplay, icon: const Icon(Icons.replay_rounded, size: 18), label: const Text('다시 듣기')),
                  const Spacer(),
                  (widget.onSpeak != null ? TextButton(onPressed: widget.onClose, child: const Text('닫기')) : FilledButton(onPressed: widget.onClose, child: const Text('닫기'))),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
