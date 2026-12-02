import '../services/script_sync.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_prefs.dart';
import '../core/embed_env.dart';
import '../core/pane.dart';
import '../core/platform.dart';
import '../core/speech_service.dart';
import '../core/theme.dart';
import '../core/vi_text.dart';
import '../services/dialogue_audio.dart';
import '../widgets/self_addr.dart';

/// 키보드 연습(사용자 지시 2026-11-25 「성조 넣는 법만 설명하고 바로 단어 따라 쓰기, 문장 따라 쓰기」).
/// 첫 화면 = 성조·글자 넣는 법(Telex) 한 장 + 「단어 따라 쓰기」「문장 따라 쓰기」 줄. 설명은 여기까지만.
/// 따라 쓰기 = 보이는 낱말·문장을 그대로 친다. 음절마다 맞으면 초록, 다 맞으면 다음으로. 틀렸다는 표시는 하지 않는다.
/// 자료: 낱말 = 절벽 단어 1–115위(assets/data/freq/freq_vi.json), 문장 = 자주 쓰는 짧은 문장(assets/data/sentences/vi_l0_sentences.json).
class TypeItem {
  final String vi, rd, ko;
  const TypeItem(this.vi, this.rd, this.ko);
}

class TypeSet {
  final String id, title, sub;
  final List<TypeItem> items;
  const TypeSet(this.id, this.title, this.sub, this.items);
}

class KeyboardData {
  static const wordAsset = 'assets/data/freq/freq_vi.json';
  /// 자주 쓰는 문장은 자기 호칭 판(em·anh·chi·toi)마다 따로 있다.
  static String sentenceAsset([String? addr, bool? south]) => 'assets/data/sentences/addr/vi_l0_${(south ?? AppPrefs.isSouth) ? '' : 'north_'}${addr ?? AppPrefs.addr}.json';

  /// 12세 이용가 — 거친 말은 따라 쓰기에 넣지 않는다.
  static const skip = {'mày', 'tao', 'thằng', 'chết'};
  static const _wordCap = 115; // 절벽 L0·L1
  static const _chunk = 20;

  static final Map<String, Future<List<TypeSet>>> _f = {};
  static Future<List<TypeSet>> load() => _f['${AppPrefs.regionKey}:${AppPrefs.addr}'] ??= _load(AppPrefs.addr, AppPrefs.isSouth);

  static List<TypeSet> parse(String words, String sentences) {
    final out = <TypeSet>[];
    final ws = [
      for (final w in ((json.decode(words) as Map<String, dynamic>)['words'] as List).cast<Map<String, dynamic>>())
        if ((w['rank'] as int) <= _wordCap && !skip.contains(w['word'])) TypeItem(w['word'] as String, w['reading'] as String? ?? '', w['ko'] as String? ?? ''),
    ];
    for (var i = 0; i < ws.length; i += _chunk) {
      final part = ws.sublist(i, i + _chunk > ws.length ? ws.length : i + _chunk);
      out.add(TypeSet('w${i ~/ _chunk + 1}', '단어 ${i ~/ _chunk + 1}', '${part.first.vi} · ${part[1].vi} · ${part[2].vi} …', part));
    }
    for (final s in ((json.decode(sentences) as Map<String, dynamic>)['sets'] as List).cast<Map<String, dynamic>>()) {
      final all = [for (final x in (s['sentences'] as List).cast<Map<String, dynamic>>()) TypeItem(x['vi'] as String, x['rd'] as String? ?? '', x['ko'] as String? ?? '')];
      for (var i = 0; i < all.length; i += _chunk) {
        final part = all.sublist(i, i + _chunk > all.length ? all.length : i + _chunk);
        out.add(TypeSet('${s['id']}_${i ~/ _chunk + 1}', '${s['title']} · ${i ~/ _chunk + 1}', part.first.vi, part));
      }
    }
    return out;
  }

  static Future<List<TypeSet>> _load(String addr, bool south) async => parse(await loadAssetString(wordAsset), await ScriptSync.instance.load(sentenceAsset(addr, south).replaceFirst('assets/data/', '')));
}

/// 다 쳐 본 묶음(묶음 id) — 저장 키는 언어 접두.
class KeyboardProgress {
  static String get _key => pk('keyboard_done_v1');
  static Future<Set<String>> done() async => ((await SharedPreferences.getInstance()).getStringList(_key) ?? const []).toSet();
  static Future<void> mark(String id) async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_key, ({...?p.getStringList(_key), id}).toList());
  }
}

class KeyboardPracticeScreen extends StatefulWidget {
  const KeyboardPracticeScreen({super.key});

  @override
  State<KeyboardPracticeScreen> createState() => _KeyboardPracticeScreenState();
}

class _KeyboardPracticeScreenState extends State<KeyboardPracticeScreen> {
  List<TypeSet>? _sets;
  Set<String> _done = {};

  @override
  void initState() {
    super.initState();
    AppPrefs.selfAddr.addListener(_load);
    AppPrefs.dialectNotifier.addListener(_load);
    _load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ensureSelfAddr(context);
    });
  }

  @override
  void dispose() {
    AppPrefs.selfAddr.removeListener(_load);
    AppPrefs.dialectNotifier.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final s = await KeyboardData.load();
    final d = await KeyboardProgress.done();
    if (mounted) {
      setState(() {
        _sets = s;
        _done = d;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final sets = _sets;
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(
        backgroundColor: AppTheme.washed,
        foregroundColor: AppTheme.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text('키보드 연습', style: TextStyle(color: AppTheme.ink, fontSize: 17, fontWeight: FontWeight.w800)),
      ),
      body: sets == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + bottomInset(context)), children: [
              const _TelexCard(),
              _head('단어 따라 쓰기'),
              for (final s in sets.where((s) => s.id.startsWith('w'))) _tile(s),
              _head('문장 따라 쓰기'),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  key: const ValueKey('kbd-addr'),
                  onTap: () => showSelfAddrDialog(context),
                  child: Row(children: [
                    const Icon(Icons.person_outline, size: 16, color: AppTheme.muted),
                    const SizedBox(width: 6),
                    Text('내 호칭: ${selfAddrLabel()} — 바꾸기', style: const TextStyle(fontSize: 12.5, color: AppTheme.accentInk, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
              for (final s in sets.where((s) => !s.id.startsWith('w'))) _tile(s),
            ]),
    );
  }

  Widget _head(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 18, 2, 6),
        child: Text(t, style: const TextStyle(color: AppTheme.ink, fontSize: 14, fontWeight: FontWeight.w800)),
      );

  Widget _tile(TypeSet s) {
    final done = _done.contains(s.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        decoration: BoxDecoration(color: AppTheme.paper, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line), boxShadow: AppTheme.shadow),
        child: Material(
          color: Colors.transparent,
          child: ListTile(
            key: ValueKey('kbd-${s.id}'),
            onTap: () async {
              await openFull(context, (_) => TypingScreen(set: s));
              _load();
            },
            title: Text('${s.title} · ${s.items.length}개', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppTheme.ink)),
            subtitle: Text(s.sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
            trailing: Icon(done ? Icons.check_circle_rounded : Icons.chevron_right_rounded, color: done ? AppTheme.langVi : AppTheme.muted),
          ),
        ),
      ),
    );
  }
}

/// 성조·글자 넣는 법 — Telex 한 장. 설명은 이것뿐.
class _TelexCard extends StatelessWidget {
  const _TelexCard();

  static const tones = [('s', 'sắc', 'á', '올림'), ('f', 'huyền', 'à', '내림'), ('r', 'hỏi', 'ả', '물음'), ('x', 'ngã', 'ã', '꺾임'), ('j', 'nặng', 'ạ', '누름')];
  static const letters = [('aa', 'â'), ('aw', 'ă'), ('ee', 'ê'), ('oo', 'ô'), ('ow', 'ơ'), ('uw', 'ư'), ('dd', 'đ')];

  @override
  Widget build(BuildContext context) {
    Widget key(String k) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: AppTheme.paper, borderRadius: BorderRadius.circular(6), border: Border.all(color: AppTheme.ink.withValues(alpha: 0.25))),
          child: Text(k, style: AppTheme.monoLabel(size: 14, color: AppTheme.ink, weight: FontWeight.w800, spacing: 0)),
        );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(AppTheme.rLg), border: Border.all(color: AppTheme.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('성조 넣는 법 (Telex)', style: TextStyle(color: AppTheme.ink, fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text('휴대폰 키보드에 「베트남어(Telex)」를 추가하세요. 글자를 먼저 치고, 성조 글쇠를 음절 끝에 칩니다.', style: TextStyle(color: AppTheme.ink2, fontSize: 12.5, height: 1.5)),
        const SizedBox(height: 10),
        Wrap(spacing: 14, runSpacing: 8, children: [
          for (final t in tones)
            Row(mainAxisSize: MainAxisSize.min, children: [
              key(t.$1),
              const SizedBox(width: 6),
              Text('${t.$3} ${t.$2}', style: const TextStyle(color: AppTheme.ink, fontSize: 13.5, fontWeight: FontWeight.w700)),
              const SizedBox(width: 4),
              Text(t.$4, style: const TextStyle(color: AppTheme.muted, fontSize: 11.5)),
            ]),
        ]),
        const SizedBox(height: 10),
        Wrap(spacing: 14, runSpacing: 8, children: [
          for (final l in letters)
            Row(mainAxisSize: MainAxisSize.min, children: [
              key(l.$1),
              const SizedBox(width: 6),
              Text(l.$2, style: const TextStyle(color: AppTheme.ink, fontSize: 15, fontWeight: FontWeight.w700)),
            ]),
        ]),
        const SizedBox(height: 10),
        Text('예: việt = ${telexOf('việt')} · được = ${telexOf('được')} · không = ${telexOf('không')}', style: const TextStyle(color: AppTheme.accentInk, fontSize: 13, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

/// 따라 쓰기 — 보이는 글을 그대로 친다. 음절마다 맞으면 초록. 다 맞으면 다음 글로.
class TypingScreen extends StatefulWidget {
  final TypeSet set;
  const TypingScreen({super.key, required this.set});

  @override
  State<TypingScreen> createState() => _TypingScreenState();
}

class _TypingScreenState extends State<TypingScreen> {
  final _c = TextEditingController();
  final _focus = FocusNode();
  int _i = 0;
  bool _hint = true;
  bool _ok = false;
  bool _finished = false;

  TypeItem get _it => widget.set.items[_i];

  @override
  void initState() {
    super.initState();
    _c.addListener(_check);
  }

  @override
  void dispose() {
    _c.dispose();
    _focus.dispose();
    SpeechService.instance.stop();
    DialogueAudio.instance.stop();
    super.dispose();
  }

  void _check() {
    final ok = viSame(_c.text, _it.vi);
    if (ok != _ok) {
      setState(() => _ok = ok);
      if (ok) speakPhrase(_it.vi);
    } else {
      setState(() {});
    }
  }

  Future<void> _next() async {
    if (_i + 1 >= widget.set.items.length) {
      await KeyboardProgress.mark(widget.set.id);
      if (mounted) setState(() => _finished = true);
      return;
    }
    setState(() {
      _i++;
      _ok = false;
    });
    _c.clear();
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.set.items.length;
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(
        backgroundColor: AppTheme.washed,
        foregroundColor: AppTheme.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text('${widget.set.title} · ${_finished ? n : _i + 1}/$n', style: const TextStyle(color: AppTheme.ink, fontSize: 16, fontWeight: FontWeight.w800)),
      ),
      body: SafeArea(
        top: false,
        child: _finished ? _doneView() : _typeView(),
      ),
    );
  }

  Widget _doneView() => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.check_circle_rounded, size: 46, color: AppTheme.langVi),
            const SizedBox(height: 12),
            Text('${widget.set.items.length}개를 다 쳐 봤어요', style: const TextStyle(color: AppTheme.ink, fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => Navigator.of(context).maybePop(), child: const Text('목록으로')),
          ]),
        ),
      );

  Widget _typeView() {
    final it = _it;
    final target = it.vi.split(' ');
    final typed = _c.text.trim().split(RegExp(r'\s+'));
    return ListView(padding: const EdgeInsets.all(16), children: [
      LinearProgressIndicator(value: _i / widget.set.items.length, backgroundColor: AppTheme.card, color: AppTheme.langVi, minHeight: 4),
      const SizedBox(height: 18),
      Center(
        child: Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 4, children: [
          for (var k = 0; k < target.length; k++)
            Text(target[k],
                key: ValueKey('kbd-syl-$k'),
                style: TextStyle(
                  fontSize: target.length <= 2 ? 40 : 28,
                  fontWeight: FontWeight.w800,
                  color: k < typed.length && viSame(typed[k], target[k]) ? AppTheme.langVi : AppTheme.ink,
                )),
        ]),
      ),
      if (it.rd.isNotEmpty) Center(child: Text(it.rd, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.accentInk))),
      Center(child: Text(it.ko, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13.5, color: AppTheme.ink2))),
      const SizedBox(height: 14),
      if (_hint)
        Center(
          child: Text('치는 순서  ${telexOf(it.vi)}', key: const ValueKey('kbd-hint'), textAlign: TextAlign.center, style: AppTheme.monoLabel(size: 14, color: AppTheme.muted, weight: FontWeight.w700, spacing: 0.5)),
        ),
      const SizedBox(height: 14),
      TextField(
        key: const ValueKey('kbd-input'),
        controller: _c,
        focusNode: _focus,
        autofocus: true,
        autocorrect: false,
        enableSuggestions: false,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) {
          if (_ok) {
            _next();
          } else {
            _focus.requestFocus();
          }
        },
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppTheme.ink),
        decoration: InputDecoration(
          hintText: '여기에 따라 쓰세요',
          filled: true,
          fillColor: AppTheme.card,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.line)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _ok ? AppTheme.langVi : AppTheme.line, width: _ok ? 2 : 1)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _ok ? AppTheme.langVi : AppTheme.accent, width: 2)),
          suffixIcon: _ok ? const Icon(Icons.check_circle_rounded, color: AppTheme.langVi) : null,
        ),
      ),
      const SizedBox(height: 12),
      Row(children: [
        TextButton.icon(onPressed: () => speakPhrase(it.vi), icon: const Icon(Icons.volume_up, size: 18), label: const Text('듣기')),
        TextButton(onPressed: () => setState(() => _hint = !_hint), child: Text(_hint ? '치는 순서 숨기기' : '치는 순서 보기')),
        const Spacer(),
        FilledButton(
          key: const ValueKey('kbd-next'),
          style: FilledButton.styleFrom(backgroundColor: _ok ? AppTheme.langVi : AppTheme.accent),
          onPressed: _next,
          child: Text(_ok ? '다음' : '건너뛰기'),
        ),
      ]),
    ]);
  }
}
