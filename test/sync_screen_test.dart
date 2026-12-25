import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greek_universe/screens/sync_screen.dart';
import 'package:greek_universe/services/content_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 묻지 않고 받지 않는다(uk 12-25): 누르기 전에는 파일 요청 0, 「나중에」는 그대로 멈춤·다시 묻지 않음, 설정에서 이어 받기.
/// 가짜 서버(HttpOverrides) — 목록 셋은 바로 답하고, 파일은 [gate] 가 열려야 답한다.
class _Server extends HttpOverrides {
  final int port;
  _Server(this.port);
  @override
  HttpClient createHttpClient(SecurityContext? c) => super.createHttpClient(c)
    ..connectionFactory = (uri, _, _) => Socket.startConnect('127.0.0.1', port);
}

void main() {
  testWidgets('첫 실행은 묻고, 「나중에」는 받지 않으며, 설정에서 이어 받는다', (t) async {
    final dir = Directory.systemTemp.createTempSync('sync');
    addTearDown(() => dir.deleteSync(recursive: true));
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path);
    SharedPreferences.setMockInitialValues({});
    const files = 20;
    var asked = 0;
    var gate = Completer<void>();
    late HttpServer server;
    await t.runAsync(() async {
      server = await HttpServer.bind('127.0.0.1', 0);
      server.listen((q) async {
        final p = q.uri.path;
        try {
          if (p.endsWith('/manifest')) {
            q.response.write(json.encode({
              'base': 'http://art.test/art',
              'items': [
                if (p.contains('/audio/'))
                  for (var i = 0; i < files; i++)
                    for (final v in ['m', 'f']) {'episode': 'e1', 'turn': i, 'voice': v, 'key': 'audio/el/e1/${i}_$v.mp4?v=1', 'ms': 1},
              ],
            }));
          } else {
            asked++;
            await gate.future;
            q.response.write('x');
          }
          await q.response.close();
        } catch (_) {}
      });
    });
    addTearDown(() => server.close(force: true));
    HttpOverrides.global = _Server(server.port);
    addTearDown(() => HttpOverrides.global = null);

    final sync = ContentSync.instance;
    Future<void> until(bool Function() ok) async {
      for (var i = 0; i < 200 && !ok(); i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(ok(), isTrue);
    }

    Future<void> open(Widget w) => t.pumpWidget(MaterialApp(key: UniqueKey(), home: w));
    Future<void> pause() => t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));

    // ① 처음 — 묻기만 하고 받지 않는다
    expect(await t.runAsync(() => sync.init()), isTrue);
    expect(sync.remaining, files);
    await open(const SyncScreen(next: Text('HOME')));
    expect(find.text('파일 $files개 · 약 1MB'), findsOneWidget);
    expect(find.textContaining('와이파이에서 받기를 권해요'), findsOneWidget);
    await pause();
    expect(asked, 0);

    // ② 「나중에」 — 앱이 열리고 받지 않으며, 다음에 켤 때 묻지 않는다
    await t.tap(find.text('나중에'));
    await until(() => find.text('HOME').evaluate().isNotEmpty && find.byType(SyncScreen).evaluate().isEmpty);
    await pause();
    expect(asked, 0);
    expect(await t.runAsync(() => sync.init()), isFalse);

    // ③ 설정에서 열기 → 받다가 「그만 받기」 → 정말 멈춤
    Future<void> openFromSettings() async {
      await open(Builder(builder: (c) => TextButton(onPressed: () => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => const SyncScreen())), child: const Text('SET'))));
      await t.tap(find.text('SET'));
      await until(() => find.text('지금 받기').evaluate().isNotEmpty);
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.text('지금 받기'));
      await t.pump();
    }

    await openFromSettings();
    await until(() => asked > 0);
    final n = asked;
    await t.tap(find.text('그만 받기'));
    await until(() => find.byType(SyncScreen).evaluate().isEmpty);
    gate.complete();
    await pause();
    expect(asked, n, reason: '멈춘 뒤에는 더 요청하지 않는다');
    expect(sync.downloading, isFalse);
    expect(sync.remaining, files);

    // 받기·멈춤을 빨리 번갈아 눌러도 마지막이 멈춤이면 받지 않고, 마지막이 받기면 받는다(uk 12-25)
    gate = Completer<void>();
    sync.download().ignore();
    await until(() => asked > n);
    sync.cancel();
    sync.download().ignore();
    expect(sync.downloading, isTrue);
    sync.cancel();
    expect(sync.downloading, isFalse);
    final m = asked;
    await pause();
    await pause();
    expect(asked, m);
    expect(sync.downloading, isFalse);
    sync.download().ignore();
    await until(() => asked > m);
    sync.cancel();
    final k = asked;
    var ended = false;
    sync.download().whenComplete(() => ended = true).ignore();
    await until(() => asked > k);
    expect(sync.downloading, isTrue);
    sync.cancel();
    await until(() => ended);
    gate.complete();

    // 성별이 바뀌어 받을 음성이 달라져도 다시 묻지 않는다
    expect(await t.runAsync(() => sync.init(female: true)), isFalse);
    expect(sync.remaining, files);
    expect(await t.runAsync(() => sync.init()), isFalse);

    // ④ 다시 열어 끝까지 받는다
    await openFromSettings();
    await until(() => find.text('모두 받았어요.').evaluate().isNotEmpty);
    expect(sync.remaining, 0);
    expect(sync.progress.value.phase, 'done');
    await t.tap(find.text('닫기'));
    await until(() => find.byType(SyncScreen).evaluate().isEmpty);
    expect(t.takeException(), isNull);
  });
}
