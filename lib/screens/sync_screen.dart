import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/theme.dart';
import '../services/content_sync.dart';

/// 시작 로딩 화면 — 그림(장면 컷·단어 그림)을 기기에 내려받는 동안 진행률을 보이고, 끝나면 다음 화면으로.
/// 「나중에」 = 앱을 먼저 열고 뒤에서 계속 받는다(사용자 지시 2026-11-04, 일본어앱 `sync_screen.dart` 를 옮김).
class SyncScreen extends StatefulWidget {
  final Widget next;
  const SyncScreen({super.key, required this.next});

  /// 이번 실행에서 내려받기를 마쳤는가 — 화면 언어를 바꿔 앱이 다시 그려질 때 이 화면을 또 띄우지 않는다(NOTICES 12-10 00:55).
  static bool passed = false;

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  bool _left = false;

  @override
  void initState() {
    super.initState();
    ContentSync.instance.download().then((_) {
      if (mounted && !_left) _go();
    });
  }

  void _go() {
    if (_left) return;
    _left = true;
    SyncScreen.passed = true;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      pageBuilder: (_, _, _) => widget.next,
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
      transitionDuration: const Duration(milliseconds: 350),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final (n, mb) = ContentSync.instance.estimate;
    return Scaffold(
      backgroundColor: AppTheme.washed,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: ValueListenableBuilder<SyncProgress>(
                valueListenable: ContentSync.instance.progress,
                builder: (context, p, _) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Text('그리스어 유니버스', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppTheme.ink, letterSpacing: -0.6)),
                  const SizedBox(height: 28),
                  const Text('그림 내려받는 중', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.ink)),
                  const SizedBox(height: 8),
                  const Text('처음 한 번만 그림을 내려받습니다. 다음부터는 바로 열립니다.', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: AppTheme.ink2, height: 1.5)),
                  const SizedBox(height: 22),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(value: p.total == 0 ? null : p.ratio, minHeight: 10, backgroundColor: AppTheme.card, color: AppTheme.langVi),
                  ),
                  const SizedBox(height: 10),
                  Text('${p.done} / ${p.total}   ·   그림 $n장 · 약 ${mb}MB', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
                  const SizedBox(height: 28),
                  OutlinedButton(
                    onPressed: _go,
                    style: OutlinedButton.styleFrom(foregroundColor: AppTheme.ink, side: const BorderSide(color: AppTheme.line), shape: const StadiumBorder()),
                    child: const Text('나중에 — 앱 먼저 열기(뒤에서 계속 받음)', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
