import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/app_prefs.dart';
import '../core/theme.dart';
import '../services/content_sync.dart';

/// 그림·음성 내려받기 화면 — 묻지 않고 받지 않는다(uk 12-25, 본보기 de).
/// 개수·크기와 와이파이 권장 글을 보이고 「지금 받기 / 나중에」를 묻는다. 「나중에」·「그만 받기」는 받기를 정말 멈춘다.
/// 두 곳에서 쓴다: ① 켤 때([next] 있음 — 끝나면 그 화면으로) ② 설정의 「그림·음성 내려받기」([next] 없음 — 끝나면 닫을 수 있다).
class SyncScreen extends StatefulWidget {
  final Widget? next;
  const SyncScreen({super.key, this.next});

  /// 이번 실행에서 이 화면을 지나갔는가 — 화면 언어를 바꿔 앱이 다시 그려질 때 또 띄우지 않는다(NOTICES 12-10 00:55).
  static bool passed = false;

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

enum _Step { checking, ask, running, failed, offline, done }

class _SyncScreenState extends State<SyncScreen> {
  final _sync = ContentSync.instance;
  bool _left = false;
  late _Step _step;

  bool get _atStart => widget.next != null;

  @override
  void initState() {
    super.initState();
    if (_sync.downloading) {
      _step = _Step.running;
      _follow();
    } else if (_atStart) {
      _step = _Step.ask; // 목록은 켤 때 이미 받았다
    } else {
      _step = _Step.checking;
      _check();
    }
  }

  Future<void> _check() async {
    final ok = await _sync.recheck(region: AppPrefs.regionKey, female: AppPrefs.isFemale);
    if (!mounted) return;
    setState(() => _step = !ok ? _Step.offline : (_sync.remaining == 0 ? _Step.done : _Step.ask));
  }

  void _start() {
    setState(() => _step = _Step.running);
    _follow();
  }

  Future<void> _follow() async {
    await _sync.download();
    if (!mounted || _left) return;
    if (_sync.remaining > 0) {
      setState(() => _step = _Step.failed);
    } else if (_atStart) {
      _go();
    } else {
      setState(() => _step = _Step.done);
    }
  }

  void _later() {
    _sync.later().ignore();
    _go();
  }

  void _go() {
    if (_left) return;
    _left = true;
    final next = widget.next;
    if (next == null) {
      Navigator.of(context).pop();
      return;
    }
    SyncScreen.passed = true;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      pageBuilder: (_, _, _) => next,
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
      transitionDuration: const Duration(milliseconds: 350),
    ));
  }

  static const _note = TextStyle(fontSize: 13, color: AppTheme.ink2, height: 1.5);

  Widget _main(String label, VoidCallback onPressed) => FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(backgroundColor: AppTheme.langVi, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(50), shape: const StadiumBorder()),
        child: Text(label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800)),
      );

  Widget _sub(String label, VoidCallback onPressed) => OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(foregroundColor: AppTheme.ink, minimumSize: const Size.fromHeight(46), side: const BorderSide(color: AppTheme.line), shape: const StadiumBorder()),
        child: Text(label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
      );

  List<Widget> _body() {
    switch (_step) {
      case _Step.checking:
        return const [Center(child: CircularProgressIndicator(strokeWidth: 3, color: AppTheme.muted))];
      case _Step.ask:
        final (n, mb) = _sync.estimate;
        return [
          const Text('회화 음성과 그림을 기기에 받아 두면 기다리지 않고 바로 듣고 볼 수 있어요.', textAlign: TextAlign.center, style: _note),
          const SizedBox(height: 14),
          Text('파일 $n개 · 약 ${mb}MB', textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppTheme.ink)),
          const SizedBox(height: 6),
          const Text('와이파이에서 받기를 권해요. 「나중에」를 고르면 받지 않고, 설정에서 언제든 받을 수 있어요.', textAlign: TextAlign.center, style: _note),
          const SizedBox(height: 22),
          _main('지금 받기', _start),
          const SizedBox(height: 10),
          _sub('나중에', _later),
        ];
      case _Step.running:
        return [
          ValueListenableBuilder<SyncProgress>(
            valueListenable: _sync.progress,
            builder: (context, p, _) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(value: p.total == 0 ? null : p.ratio, minHeight: 10, backgroundColor: AppTheme.card, color: AppTheme.langVi),
              ),
              const SizedBox(height: 10),
              Text('${p.done} / ${p.total}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
            ]),
          ),
          const SizedBox(height: 28),
          _sub(_atStart ? '그만 받고 앱 열기' : '그만 받기', _later),
        ];
      case _Step.failed:
        return [
          Text('파일 ${_sync.remaining}개를 받지 못했어요.', textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.ink)),
          const SizedBox(height: 22),
          _main('다시 받기', _start),
          const SizedBox(height: 10),
          _sub(_atStart ? '앱 열기' : '닫기', _go),
        ];
      case _Step.offline:
        return [
          const Text('네트워크에 연결하지 못했습니다. 와이파이·데이터를 확인해 주세요.', textAlign: TextAlign.center, style: _note),
          const SizedBox(height: 22),
          _main('다시 시도', () {
            setState(() => _step = _Step.checking);
            _check();
          }),
          const SizedBox(height: 10),
          _sub('닫기', _go),
        ];
      case _Step.done:
        return [
          const Text('모두 받았어요.', textAlign: TextAlign.center, style: _note),
          const SizedBox(height: 22),
          _sub('닫기', _go),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.washed,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 364),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text('그리스어 유니버스', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppTheme.ink, letterSpacing: -0.6)),
                const SizedBox(height: 28),
                Text(_step == _Step.running ? '그림·음성을 내려받는 중' : '그림·음성 내려받기',
                    textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.ink)),
                const SizedBox(height: 10),
                ..._body(),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
