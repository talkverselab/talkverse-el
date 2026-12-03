import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../account/entitlement.dart';
import '../core/app_prefs.dart';
import '../core/theme.dart';
import '../data/models/dialogue.dart';
import '../services/custom_script_service.dart';
import '../widgets/episode_play_pane.dart';

// 일본어앱 `custom_script_screen.dart`(ja ceb91c3)를 옮김 — 이 앱은 한국어 화면만 있어 tr 은 그대로 돌려준다.
String tr(String s) => s;
String trf(String s, List<Object> a) {
  var out = s;
  for (var i = 0; i < a.length; i++) {
    out = out.replaceAll('{$i}', '${a[i]}');
  }
  return out;
}

class AppColors {
  static const washi = AppTheme.washed, washiDeep = AppTheme.card, sumi = AppTheme.ink, muted = AppTheme.muted, line = AppTheme.line;
  static const beni = AppTheme.accent, beniDeep = AppTheme.accentInk, kin = AppTheme.accentInk, matcha = AppTheme.langVi;
  static const kinDeep = Color(0xFFB7791F), ai = AppTheme.accentInk;
}

/// 「맞춤 회화 만들기」 — 2026-11-02. 도메인(주제) · 상황 · 레벨을 고르면 그 사람만의 편 1개를 서버가 만든다(비동기, 몇 분~).
/// 위: 「내 맞춤 회화」 서랍(만드는 중·완성·실패) / 아래: 입력 3단계 + 만들기. 첫 1편 무료.
/// 계약·흐름: `docs/CUSTOM_SCRIPT_API.md`.
class CustomScriptScreen extends StatefulWidget {
  const CustomScriptScreen({super.key});
  @override
  State<CustomScriptScreen> createState() => _CustomScriptScreenState();
}

class _CustomScriptScreenState extends State<CustomScriptScreen> {
  final _svc = CustomScriptService.instance;
  final _situation = TextEditingController();
  final _name = TextEditingController();
  String _domain = 'life';
  String _level = 'R1';
  bool _loading = true;
  bool _sending = false;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _svc.ensureLoaded().then((_) async {
      if (_name.text.isEmpty) _name.text = AppPrefs.learnerName.value;
      if (mounted) setState(() => _loading = false);
      await _refresh();
      _poll = Timer.periodic(const Duration(seconds: 60), (_) => _refresh());
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    _situation.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (!_svc.items.any((e) => e.isWorking)) return;
    final changed = await _svc.refresh();
    if (changed && mounted) setState(() {});
  }

  Future<void> _create() async {
    final sit = _situation.text.trim();
    if (sit.isEmpty) {
      _snack(tr('상황을 한 줄 적어 주세요'), AppColors.beni);
      return;
    }
    setState(() => _sending = true);
    final r = await _svc.create(domain: _domain, situation: sit, level: _level, name: _name.text);
    if (!mounted) return;
    setState(() => _sending = false);
    if (r.item != null) {
      _situation.clear();
      _snack(tr('접수됐어요. 몇 분 뒤 「내 맞춤 회화」에 들어와요'), AppColors.matcha);
      setState(() {});
      return;
    }
    switch (r.error) {
      case 'paid_required':
        if (Entitlement.premium) {
          _snack(tr('이용권은 있지만 서버가 확인하지 못했어요. 로그인 상태를 확인해 주세요'), AppColors.kinDeep);
        } else {
          _snack(tr('첫 1편은 무료예요. 다음 편부터는 이용권이 필요해요'), AppColors.kinDeep);
          Entitlement.showPaywall(context);
        }
      case 'monthly_limit':
        _snack(trf('이번 달 맞춤 회화를 모두 만들었어요({0}편). 다음 달 1일(한국 시간)에 다시 만들 수 있어요', [_svc.lastLimit ?? 5]), AppColors.kinDeep);
      case 'daily_limit':
        _snack(tr('맞춤 회화는 하루 1편까지예요. 내일(한국 시간) 다시 만들어 주세요'), AppColors.kinDeep);
      case 'offline':
        _snack(tr('지금은 만들 수 없어요. 잠시 뒤 다시 시도해 주세요'), AppColors.beni);
      default:
        _snack('${tr('오류')}: ${r.error}', AppColors.beni);
    }
  }

  void _snack(String msg, Color color) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 720;
    final form = _Form(
      domain: _domain,
      level: _level,
      situation: _situation,
      name: _name,
      sending: _sending,
      onDomain: (d) => setState(() => _domain = d),
      onLevel: (l) => setState(() => _level = l),
      onSuggest: (s) => setState(() => _situation.text = s),
      onCreate: _create,
    );
    final drawer = _Drawer(items: _svc.items, onRefresh: () async {
      await _svc.refresh();
      if (mounted) setState(() {});
    }, onRemove: (id) async {
      await _svc.remove(id);
      if (mounted) setState(() {});
    });
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(
        title: Text(tr('맞춤 회화 만들기'), style: const TextStyle(color: AppColors.sumi, fontWeight: FontWeight.w800, fontSize: 16)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.beni))
          : wide && MediaQuery.sizeOf(context).width >= 1000
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(flex: 6, child: ListView(padding: EdgeInsets.fromLTRB(16, 8, 8, 24 + MediaQuery.paddingOf(context).bottom), children: [form])),
                  Expanded(flex: 5, child: ListView(padding: EdgeInsets.fromLTRB(8, 8, 16, 24 + MediaQuery.paddingOf(context).bottom), children: [drawer])),
                ])
              : ListView(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + MediaQuery.paddingOf(context).bottom),
                  children: [if (_svc.items.isNotEmpty) ...[drawer, const SizedBox(height: 16)], form],
                ),
    );
  }
}

class _Form extends StatelessWidget {
  final String domain, level;
  final TextEditingController situation, name;
  final bool sending;
  final ValueChanged<String> onDomain, onLevel, onSuggest;
  final VoidCallback onCreate;
  const _Form({
    required this.domain,
    required this.level,
    required this.situation,
    required this.name,
    required this.sending,
    required this.onDomain,
    required this.onLevel,
    required this.onSuggest,
    required this.onCreate,
  });

  @override
  Widget build(BuildContext context) {
    final sugg = CustomScriptService.suggestions[domain] ?? const <String>[];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.line)),
        child: Row(children: [
          const Text('✨', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(tr('주제·상황·레벨을 고르면 나만의 회화 1편을 만들어 드려요. 완성까지 몇 분 걸리고, 첫 1편은 무료예요.'),
                style: const TextStyle(fontSize: 12.5, color: AppColors.sumi, height: 1.45)),
          ),
        ]),
      ),
      _step(1, tr('어느 주제?')),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final isl in CustomScriptService.domains)
            ChoiceChip(
              label: Text('${CustomScriptService.domainEmoji[isl]} ${CustomScriptService.domainKo[isl]}'),
              selected: domain == isl,
              onSelected: (_) => onDomain(isl),
              selectedColor: AppColors.beni.withValues(alpha: 0.14),
              labelStyle: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: domain == isl ? AppColors.beniDeep : AppColors.sumi),
              side: BorderSide(color: domain == isl ? AppColors.beni : AppColors.line),
            ),
        ],
      ),
      _step(2, tr('어떤 상황?')),
      TextField(
        controller: situation,
        maxLength: 120,
        maxLines: 2,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.sumi),
        decoration: InputDecoration(
          hintText: tr('예: 호텔에 늦게 도착해서 체크인'),
          hintStyle: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w500),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.line)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.line)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.beni, width: 1.5)),
        ),
      ),
      if (sugg.isNotEmpty) ...[
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final s in sugg)
              ActionChip(
                label: Text(tr(s), style: const TextStyle(fontSize: 11.5, color: AppColors.ai, fontWeight: FontWeight.w700)),
                onPressed: () => onSuggest(tr(s)),
                side: BorderSide(color: AppColors.ai.withValues(alpha: 0.4)),
                backgroundColor: AppColors.ai.withValues(alpha: 0.06),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
      ],
      _step(3, tr('레벨')),
      SegmentedButton<String>(
        showSelectedIcon: false,
        style: SegmentedButton.styleFrom(visualDensity: VisualDensity.compact, textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
        segments: [for (final lv in CustomScriptService.levels) ButtonSegment(value: lv, label: Text(CustomScriptService.levelKo[lv]!))],
        selected: {level},
        onSelectionChanged: (s) => onLevel(s.first),
      ),
      const SizedBox(height: 14),
      TextField(
        controller: name,
        maxLength: 20,
        style: const TextStyle(fontSize: 14, color: AppColors.sumi),
        decoration: InputDecoration(
          labelText: tr('내 이름(선택) — 회화 속 「나」로 나와요'),
          labelStyle: const TextStyle(fontSize: 12, color: AppColors.muted),
          isDense: true,
          counterText: '',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.line)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.line)),
        ),
      ),
      const SizedBox(height: 16),
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: sending ? null : onCreate,
          style: FilledButton.styleFrom(backgroundColor: AppColors.beni, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: const StadiumBorder()),
          icon: sending ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.auto_awesome),
          label: Text(sending ? tr('보내는 중…') : tr('나만의 회화 만들기'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        ),
      ),
      const SizedBox(height: 6),
      Center(child: Text(_usage(), textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, color: AppColors.muted, height: 1.4))),
    ]);
  }

  /// 한도 안내(2026-11-09): 무료 평생 1편 / 이용권 한 달 5편 / 종합 이용권 한 달 10편 · 하루 1편(한국 시간).
  String _usage() {
    final svc = CustomScriptService.instance;
    if (!Entitlement.premium) return tr('무료 1편 · 이용권이 있으면 한 달 5편(하루 1편) · 완성되면 「내 맞춤 회화」에');
    final cap = svc.lastLimit ?? 5;
    return trf('이번 달 {0}/{1}편 · 하루 1편 · 완성되면 「내 맞춤 회화」에', [svc.usedThisMonth().clamp(0, cap), cap]);
  }

  Widget _step(int n, String title) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 18, 0, 8),
        child: Row(children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.sumi, shape: BoxShape.circle),
            child: Text('$n', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.sumi)),
        ]),
      );
}

class _Drawer extends StatelessWidget {
  final List<CustomScriptItem> items;
  final Future<void> Function() onRefresh;
  final Future<void> Function(String id) onRemove;
  const _Drawer({required this.items, required this.onRefresh, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text(tr('내 맞춤 회화'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.sumi)),
        const SizedBox(width: 6),
        Text('${items.length}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
        const Spacer(),
        if (items.any((e) => e.isWorking))
          TextButton.icon(onPressed: onRefresh, icon: const Icon(Icons.refresh, size: 16), label: Text(tr('새로고침'), style: const TextStyle(fontSize: 12))),
      ]),
      const SizedBox(height: 6),
      if (items.isEmpty)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.line)),
          child: Text(tr('아직 없어요. 아래에서 첫 편을 만들어 보세요.'), style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
        ),
      for (final it in items) _Row(item: it, onRemove: () => onRemove(it.id)),
    ]);
  }
}

class _Row extends StatelessWidget {
  final CustomScriptItem item;
  final VoidCallback onRemove;
  const _Row({required this.item, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final d = item.dialogue;
    final emoji = CustomScriptService.domainEmoji[item.domain] ?? '💬';
    final title = d?.title ?? item.situation;
    final (label, color) = switch (item.status) {
      'ready' => (tr('완성'), AppColors.matcha),
      'failed' => (tr('실패'), AppColors.beni),
      'writing' => (tr('쓰는 중'), AppColors.ai),
      _ => (tr('대기 중'), AppColors.kinDeep),
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.line), boxShadow: AppTheme.shadow),
      child: ListTile(
        onTap: item.isReady ? () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => _CustomEpisode(dialogue: d!))) : null,
        leading: Text(emoji, style: const TextStyle(fontSize: 24)),
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.sumi)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Row(children: [
            _pill(label, color),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '${CustomScriptService.levelKo[item.level] ?? item.level} · ${CustomScriptService.domainKo[item.domain] ?? item.domain}'
                '${d != null ? ' · ${trf('{0}턴', [d.lines.length])}' : ''}'
                '${item.status == 'failed' && item.error != null ? ' · ${item.error}' : ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: AppColors.muted),
              ),
            ),
          ]),
        ),
        trailing: item.isReady
            ? const Icon(Icons.chevron_right, color: AppColors.muted)
            : item.isWorking
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.ai))
                : IconButton(tooltip: tr('닫기'), icon: const Icon(Icons.close, size: 18, color: AppColors.muted), onPressed: onRemove),
      ),
    );
  }

  Widget _pill(String t, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
        child: Text(t, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: c)),
      );
}

/// 맞춤 회화 메뉴를 보일지 — 작성기(uk 공용)가 켜지고 사용자가 정하기 전까지 false(CURRICULUM_SPEC §11). 켜면 true 로.
const bool kCustomScriptLive = false;

/// 주제별 회화 홈 상단 진입 카드.
class CustomScriptEntryCard extends StatelessWidget {
  const CustomScriptEntryCard({super.key});
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CustomScriptScreen())),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [AppColors.beni, AppColors.kin], begin: Alignment.centerLeft, end: Alignment.centerRight),
            borderRadius: BorderRadius.circular(14),
            boxShadow: AppTheme.shadow,
          ),
          child: Row(children: [
            const Text('✨', style: TextStyle(fontSize: 22)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('맞춤 회화 만들기'), style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900)),
                const SizedBox(height: 2),
                Text(tr('주제·상황·레벨을 고르면 나만의 1편 · 첫 편 무료'), style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 11)),
              ]),
            ),
            const Icon(Icons.chevron_right, color: Colors.white),
          ]),
        ),
      );
}

/// 완성된 맞춤 회화 한 편 — 편 화면과 같은 리더.
class _CustomEpisode extends StatelessWidget {
  final Dialogue dialogue;
  const _CustomEpisode({required this.dialogue});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppTheme.washed,
        appBar: AppBar(backgroundColor: AppTheme.washed, foregroundColor: AppTheme.ink, elevation: 0, title: Text(dialogue.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
        body: EpisodePlayPane(dialogue: dialogue, emoji: '✨'),
      );
}
