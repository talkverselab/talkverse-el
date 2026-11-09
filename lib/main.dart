import 'package:flutter/material.dart';

import 'embed.dart';

/// 단독 앱 — 초기화·화면은 embed.dart(통합 앱 Talkverse 와 같은 두 함수).
void main() async {
  await embedInit();
  runApp(embedApp());
}
