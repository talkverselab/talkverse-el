import 'dart:convert';

import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/speech_service.dart';
import '../core/theme.dart';
import '../services/script_sync.dart';
import 'word_flashcard_screen.dart';

/// 말하기 시험 실전연습(사용자 2026-12-03): 기본/업그레이드를 고르고 → 한국어 질문에 답하면 →
/// 그 사람에게 맞는 답안 원고가 만들어지고 → 그 원고를 외운다.
/// 자료 `opi/practice_el.json`(tools/build_opi_practice_vi.py) = {topics:[{id,group,title,q,slots,basic,upgraded}]}.
class OpiPractice {
  static Future<List<Map<String, dynamic>>>? _f;
  static Future<List<Map<String, dynamic>>> load() => _f ??= ScriptSync.instance
      .load('opi/practice_el.json')
      .then((raw) => ((jsonDecode(raw) as Map<String, dynamic>)['topics'] as List).cast<Map<String, dynamic>>());
  static void clear() => _f = null;

  static final _ref = RegExp(r'\{(\w+)(?::([^}\]]+))?\}(?:\[([^\]]+)\])?');

  /// 받침이 있는가 — 한글은 종성으로, 숫자는 읽는 소리로, 그 밖(로마자 이름 등)은 없는 것으로 본다. 반환 = 종성 번호(없으면 0).
  static int batchim(String w) {
    final t = w.replaceAll(RegExp(r'[)\s]+$'), '');
    if (t.isEmpty) return 0;
    final c = t.codeUnitAt(t.length - 1);
    if (c >= 0xAC00 && c <= 0xD7A3) return (c - 0xAC00) % 28;
    return '013678'.contains(t[t.length - 1]) ? 1 : 0;
  }

  /// 베트남어 틀 채우기 — {칸} 에 고른 베트남어.
  static String fillVi(String tpl, Map<String, dynamic> slots, Map<String, String> ans) => tpl.replaceAllMapped(RegExp(r'\{(\w+)\}'), (m) {
        final o = option(slots[m.group(1)], ans[m.group(1)]);
        return o == null ? (ans[m.group(1)] ?? '') : o['vi'] as String;
      });

  /// 한국어 틀 채우기 — {칸} = 보기 이름, {칸:꼴} = 그 꼴, 뒤의 [이/가] 는 받침에 맞춰.
  /// 화면 언어가 한국어가 아니고 틀의 번역이 있으면 번역 틀을 채운다 — 보기도 번역된 말로 넣고 조사는 붙이지 않는다.
  static String fillKo(String tpl, Map<String, dynamic> slots, Map<String, String> ans) {
    if (UiLang.code != 'ko') {
      final t = UiLang.tr(tpl);
      if (t != tpl) {
        return t.replaceAllMapped(_ref, (m) {
          final o = option(slots[m.group(1)], ans[m.group(1)]);
          if (o == null) return ans[m.group(1)] ?? '';
          return UiLang.tr((m.group(2) == null ? null : (o['f'] as Map?)?[m.group(2)] as String?) ?? o['ko'] as String);
        });
      }
    }
    return _fillKo(tpl, slots, ans);
  }

  static String _fillKo(String tpl, Map<String, dynamic> slots, Map<String, String> ans) => tpl.replaceAllMapped(_ref, (m) {
        final o = option(slots[m.group(1)], ans[m.group(1)]);
        var w = o == null ? (ans[m.group(1)] ?? '') : ((m.group(2) == null ? null : (o['f'] as Map?)?[m.group(2)] as String?) ?? o['ko'] as String);
        final josa = m.group(3);
        if (josa != null) {
          final p = josa.split('/'), b = batchim(w);
          w += (b == 0 || (josa == '으로/로' && b == 8)) ? p[1] : p[0];
        }
        return w;
      });

  static Map<String, dynamic>? option(dynamic slot, String? key) {
    final opts = ((slot as Map?)?['options'] as List?)?.cast<Map<String, dynamic>>();
    if (opts == null || key == null) return null;
    return opts.where((o) => o['ko'] == key).firstOrNull;
  }
}

class OpiPracticeScreen extends StatefulWidget {
  final Map<String, dynamic> topic;
  const OpiPracticeScreen({super.key, required this.topic});
  @override
  State<OpiPracticeScreen> createState() => _OpiPracticeScreenState();
}

class _OpiPracticeScreenState extends State<OpiPracticeScreen> {
  String? _level; // basic | upgraded
  int _step = 0; // 몇 번째 질문
  final Map<String, String> _ans = {};
  final _text = TextEditingController();
  bool _loaded = false;

  List<Map<String, dynamic>> get _slots => (widget.topic['slots'] as List).cast<Map<String, dynamic>>();
  Map<String, dynamic> get _slotMap => {for (final s in _slots) s['id'] as String: s};
  String get _key => 'opi_practice_${widget.topic['id']}';

  /// 이 단계 원고에 쓰이는 칸만 묻는다(기본은 질문이 더 적다).
  List<Map<String, dynamic>> get _asked {
    final used = <String>{};
    for (final l in (widget.topic[_level] as List)) {
      for (final m in RegExp(r'\{(\w+)').allMatches('${l['vi']} ${l['ko']}')) {
        used.add(m.group(1)!);
      }
    }
    return [for (final s in _slots) if (used.contains(s['id'])) s];
  }

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final raw = p.getString(_key);
      if (raw != null) {
        try {
          final j = jsonDecode(raw) as Map<String, dynamic>;
          _level = j['level'] as String?;
          _ans.addAll((j['ans'] as Map).cast<String, String>());
          if (_level != null) _step = _asked.length; // 저장된 원고가 있으면 바로 원고로
        } catch (_) {}
      }
      if (mounted) setState(() => _loaded = true);
    });
  }

  @override
  void dispose() {
    _text.dispose();
    SpeechService.instance.stop();
    super.dispose();
  }

  Future<void> _save() async => (await SharedPreferences.getInstance()).setString(_key, jsonEncode({'level': _level, 'ans': _ans}));

  void _answer(String id, String v) {
    setState(() {
      _ans[id] = v;
      _step++;
      _text.clear();
    });
    _save();
  }

  void _restart() => setState(() {
        _level = null;
        _step = 0;
        _ans.clear();
      });

  List<(String, String)> get _script => [
        for (final l in (widget.topic[_level] as List).cast<Map<String, dynamic>>())
          (OpiPractice.fillVi(l['vi'] as String, _slotMap, _ans), OpiPractice.fillKo(l['ko'] as String, _slotMap, _ans)),
      ];

  @override
  Widget build(BuildContext context) {
    final t = widget.topic;
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(title: Text('실전연습 · ${t['title']}')),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator(color: AppTheme.accent))
          : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
              _question(t),
              const SizedBox(height: 14),
              if (_level == null) ..._pickLevel() else if (_step < _asked.length) ..._ask(_asked[_step]) else ..._result(),
            ]),
    );
  }

  Widget _question(Map<String, dynamic> t) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(AppTheme.rLg), border: Border.all(color: AppTheme.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('시험관의 질문', style: TextStyle(color: AppTheme.muted, fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text(t['q']['vi'] as String, style: const TextStyle(color: AppTheme.ink, fontSize: 16.5, fontWeight: FontWeight.w800, height: 1.4))),
            IconButton(
              key: const ValueKey('opi-q-speak'),
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.volume_up, color: AppTheme.accentInk),
              onPressed: () => SpeechService.instance.speak(t['q']['vi'] as String),
            ),
          ]),
          Text(t['q']['ko'] as String, style: const TextStyle(color: AppTheme.ink2, fontSize: 13.5, height: 1.4)),
        ]),
      );

  List<Widget> _pickLevel() => [
        const Padding(
          padding: EdgeInsets.fromLTRB(4, 4, 4, 10),
          child: Text('어떤 답안으로 연습할까요?', style: TextStyle(color: AppTheme.ink, fontSize: 15, fontWeight: FontWeight.w800)),
        ),
        _choice('opi-level-basic', '기본 문장', '짧고 쉬운 문장으로 빠짐없이 답하기', () => setState(() => _level = 'basic')),
        _choice('opi-level-upgraded', '업그레이드 문장', '이유와 연결하는 말을 넣어 길게 답하기', () => setState(() => _level = 'upgraded')),
      ];

  List<Widget> _ask(Map<String, dynamic> s) {
    final opts = (s['options'] as List?)?.cast<Map<String, dynamic>>();
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
        child: Text('질문 ${_step + 1}/${_asked.length}', style: const TextStyle(color: AppTheme.muted, fontSize: 12, fontWeight: FontWeight.w700)),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
        child: Text(s['ask'] as String, style: const TextStyle(color: AppTheme.ink, fontSize: 16, fontWeight: FontWeight.w800)),
      ),
      if (opts != null)
        for (final o in opts) _choice('opi-opt-${s['id']}-${o['ko']}', o['ko'] as String, o['vi'] as String, () => _answer(s['id'] as String, o['ko'] as String))
      else ...[
        TextField(
          key: const ValueKey('opi-text'),
          controller: _text,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (v) => v.trim().isEmpty ? null : _answer(s['id'] as String, v.trim()),
          decoration: InputDecoration(
            hintText: UiLang.tr('예: Alex'),
            filled: true,
            fillColor: AppTheme.paper,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.line)),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 48,
          child: FilledButton(
            key: const ValueKey('opi-text-ok'),
            onPressed: () => _text.text.trim().isEmpty ? null : _answer(s['id'] as String, _text.text.trim()),
            child: const Text('다음'),
          ),
        ),
      ],
      if (_step > 0) TextButton(onPressed: () => setState(() => _step--), child: const Text('앞 질문으로')),
    ];
  }

  List<Widget> _result() {
    final lines = _script;
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
        child: Text('내 답안 · ${_level == 'basic' ? '기본 문장' : '업그레이드 문장'}', style: const TextStyle(color: AppTheme.ink, fontSize: 15, fontWeight: FontWeight.w800)),
      ),
      for (var i = 0; i < lines.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: AppTheme.paper,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppTheme.line)),
            child: InkWell(
              key: ValueKey('opi-line-$i'),
              borderRadius: BorderRadius.circular(12),
              onTap: () => SpeechService.instance.speak(lines[i].$1),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(lines[i].$1, style: const TextStyle(color: AppTheme.ink, fontSize: 16, fontWeight: FontWeight.w800, height: 1.4)),
                      const SizedBox(height: 3),
                      Text(lines[i].$2, style: const TextStyle(color: AppTheme.ink2, fontSize: 13.5, height: 1.45)),
                    ]),
                  ),
                  const Padding(padding: EdgeInsets.only(left: 6, top: 2), child: Icon(Icons.volume_up, size: 18, color: AppTheme.muted)),
                ]),
              ),
            ),
          ),
        ),
      const SizedBox(height: 6),
      SizedBox(
        height: 50,
        child: FilledButton.icon(
          key: const ValueKey('opi-memorize'),
          icon: const Icon(Icons.style, size: 18),
          label: Text('이 답안 외우기 · ${lines.length}문장'),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => WordFlashcardScreen(title: '${widget.topic['title']} 답안 외우기', cards: [for (final l in lines) WordCard(l.$1, '', l.$2)])),
          ),
        ),
      ),
      const SizedBox(height: 8),
      OutlinedButton(key: const ValueKey('opi-restart'), onPressed: _restart, child: const Text('처음부터 다시 만들기')),
    ];
  }

  Widget _choice(String key, String title, String sub, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: AppTheme.paper,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppTheme.line)),
          child: ListTile(
            key: ValueKey(key),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            title: Text(title, style: const TextStyle(color: AppTheme.ink, fontSize: 15, fontWeight: FontWeight.w800)),
            subtitle: Text(sub, style: const TextStyle(color: AppTheme.muted, fontSize: 12.5)),
            trailing: const Icon(Icons.chevron_right, color: AppTheme.muted),
            onTap: onTap,
          ),
        ),
      );
}
