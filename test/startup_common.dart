import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greek_universe/core/embed_env.dart';
import 'package:greek_universe/data/repositories/dialogue_repository.dart';
import 'package:greek_universe/embed.dart';
import 'package:greek_universe/screens/splash_screen.dart';
import 'package:greek_universe/services/script_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 켜기 시험 — embedInit 은 실행마다 한 번만 도므로 단독·통합을 파일 둘로 나눠 부른다.
/// 서버 원고 답이 오지 않아도 ① embedInit 이 곧 끝나고 시작 화면이 보이며 ② 정한 시간(3초) 뒤 앱이 열리고 ③ 늦게 온 원고가 그때 반영된다.
void startupTest({required bool embedded}) {
  testWidgets('서버가 답하지 않아도 첫 화면이 바로 나온다(통합 $embedded)', (t) async {
    final dir = Directory.systemTemp.createTempSync('startup');
    addTearDown(() => dir.deleteSync(recursive: true));
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path);
    SharedPreferences.setMockInitialValues({});
    expect(ScriptSync.startupWait, const Duration(seconds: 3));
    ScriptSync.startupWait = const Duration(seconds: 8); // 바쁜 기계에서 준비가 늦어도 「기다림」과 헷갈리지 않게
    final index = Completer<String?>();
    Future<void> until(bool Function() ok) async {
      for (var i = 0; i < 300 && !ok(); i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await t.pump();
      }
    }

    const file = 'cliff/startup_test.json', body = '{"late":true}';
    ScriptSync.instance = ScriptSync.forTest(
      dir: Directory('${dir.path}/script'),
      fetch: (u) => u.endsWith('/index.json') ? index.future : Future.value(body),
      baseline: {'rev': 1, 'files': <String, dynamic>{}},
    );

    final sw = Stopwatch()..start();
    await t.runAsync(() => embedInit(embedded: embedded));
    expect(sw.elapsed, lessThan(ScriptSync.startupWait), reason: '서버를 기다리지 않는다');
    expect(Embed.embedded, embedded);
    await t.pumpWidget(embedApp());
    expect(find.byType(StartingScreen), findsOneWidget);
    expect(find.text('Ελληνικά'), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);

    await until(() => find.byType(StartingScreen).evaluate().isEmpty);
    expect(index.isCompleted, isFalse);
    expect(find.byType(StartingScreen), findsNothing);
    expect(find.byType(SplashScreen), findsOneWidget);

    final before = DialogueRepository.revision.value;
    index.complete(json.encode({'rev': 2, 'files': {file: sha1.convert(utf8.encode(body)).toString().substring(0, 12)}}));
    await until(() => DialogueRepository.revision.value > before);
    expect(ScriptSync.instance.rev, 2);
    expect(DialogueRepository.revision.value, before + 1, reason: '열린 목록 화면이 다시 읽는다');
    expect(await t.runAsync(() => ScriptSync.instance.load(file)), body);
    await t.pump();
    expect(t.takeException(), isNull);
  });
}
