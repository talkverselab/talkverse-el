import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show ByteData, rootBundle;

/// 통합 앱(Talkverse, `~/talkverse/talkverse-app`) 임베드 환경 — EMBED_GUIDE.md(2026-11-09). 단독 앱이면 [embedded] = false 로 지금과 같다.
class Embed {
  Embed._();
  static bool embedded = false;
  static VoidCallback? onSwitchLanguage; // 있으면 프로필 설정 맨 위에 「다른 언어 배우기」
  static const package = 'vietnamese_universe';
  static const code = 'vi';
}

/// 에셋 경로 — 통합 앱이 패키지로 부르면 `packages/vietnamese_universe/assets/…`.
String assetPath(String p) => Embed.embedded && !p.startsWith('packages/') ? 'packages/${Embed.package}/$p' : p;

/// Image.asset 의 package 인자(단독 앱이면 null).
String? get assetPackage => Embed.embedded ? Embed.package : null;

/// audioplayers AssetSource 의 앞부분(플레이어마다 `audioCache = AudioCache(prefix: audioPrefix)`).
String get audioPrefix => Embed.embedded ? 'packages/${Embed.package}/assets/' : 'assets/';

/// 앱 글꼴 이름(패키지 글꼴은 통합 앱에서 `packages/<패키지>/<이름>`).
String fontName(String family) => Embed.embedded ? 'packages/${Embed.package}/$family' : family;

/// 이 언어 전용 저장 이름(SharedPreferences 키·파일·폴더) — `vi_` 접두. 학습자 이름·성별·로그인은 접두 없이 공유.
String pk(String key) => '${Embed.code}_$key';

/// rootBundle 대신 — 통합 앱에서는 패키지 접두를 붙여 읽는다.
Future<String> loadAssetString(String p) => rootBundle.loadString(assetPath(p));
Future<ByteData> loadAssetBytes(String p) => rootBundle.load(assetPath(p));
