import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greek_universe/data/repositories/dialogue_repository.dart';
import 'package:greek_universe/screens/dialogue_home_screen.dart';
import 'package:greek_universe/services/script_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 원고가 홈이 열린 뒤에 도착해도 열려 있는 회화 목록이 스스로 새것으로 바뀐다(12-25).
void main() {
  testWidgets('열린 회화 목록이 늦게 온 원고로 다시 그려진다', (t) async {
    SharedPreferences.setMockInitialValues({});
    final dir = Directory.systemTemp.createTempSync('late_script');
    addTearDown(() => dir.deleteSync(recursive: true));
    const list = 'dialogues/south/index.json';
    final body = json.encode({'episodes': ['R1/essential/tv_01.json']});
    ScriptSync.instance = ScriptSync.forTest(
      dir: dir,
      fetch: (u) async => u.endsWith('$list?v=${_sha(body)}') ? body : json.encode({'rev': 2, 'files': {list: _sha(body)}}),
      baseline: {'rev': 1, 'files': <String, dynamic>{}},
    );
    Future<void> until(Finder f) async {
      for (var i = 0; i < 400 && f.evaluate().isEmpty; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump();
      }
    }

    await t.pumpWidget(const MaterialApp(home: DialogueHomeScreen()));
    await until(find.textContaining(RegExp(r'^주제 \d+개')));
    final one = find.text('주제 1개 · 1편');
    expect(one, findsNothing);

    expect(await t.runAsync(() => ScriptSync.instance.refresh()), isTrue);
    DialogueRepository.clearAll();
    await until(one);
    expect(one, findsOneWidget);
  });
}

String _sha(String s) => sha1.convert(utf8.encode(s)).toString().substring(0, 12);
