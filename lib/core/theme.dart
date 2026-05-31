import 'package:flutter/material.dart';

/// Cosmic + dreamy 테마.
/// - 우주(스플래시/솔라시스템): 딥 네이비 별필드 + 오로라 글로우
/// - 몽환(로그인/온보딩): 부드러운 하늘빛 그라데이션 + serif 타이틀
class AppTheme {
  // ── 우주(다크지만 최대한 밝게) ───────────────
  static const spaceTop = Color(0xFF1B2452); // 밝은 네이비(상단)
  static const spaceMid = Color(0xFF273164);
  static const spaceBottom = Color(0xFF394390); // 보랏빛 밝은 네이비(하단)

  // ── 오로라 / 파스텔 액센트 ───────────────────
  static const aurora = Color(0xFF9B7BFF); // 보라 (메인 액센트)
  static const auroraPink = Color(0xFFFF9EC4); // 핑크
  static const auroraCyan = Color(0xFF66E0E0); // 시안
  static const gold = Color(0xFFFFD68A); // 금빛 별

  // 캐릭터 팔레트 — Comet Ranger(연보라 라일락) 계열
  static const violetDeep = Color(0xFF9C86DF);   // 라일락 그림자
  static const violet = Color(0xFFC5B4FB);       // 본색(라일락)
  static const violetBright = Color(0xFFE7DDFE); // 밝은 라일락
  static const violetLight = Color(0xFFF7F3FF);  // 가장 연한 하이라이트
  static const eyeDark = Color(0xFF3A2566);      // 눈동자/디테일

  // 망토 — 코멧 레드
  static const capeRed = Color(0xFFFF6B7A);
  static const capeRedDeep = Color(0xFFE0455A);

  // ── 몽환 하늘(라이트) ────────────────────────
  static const skyTop = Color(0xFF6FB1EC); // 맑은 하늘
  static const skyMid = Color(0xFFBFE0F5);
  static const skyBottom = Color(0xFFFDF6F4); // 옅은 살구빛 지평선

  // 행성/궤도 팔레트 (레벨별 색)
  static const planetPalette = <Color>[
    Color(0xFFFF9EC4), // 핑크
    Color(0xFF9B7BFF), // 보라
    Color(0xFF66E0E0), // 시안
    Color(0xFFFFD68A), // 금
    Color(0xFF7FD1A6), // 민트그린
    Color(0xFFFF8A6B), // 코랄
    Color(0xFF8AB4FF), // 하늘
  ];

  // ── 레거시(구 베트남 테마) — 보존된 화면 호환용 ──
  static const brand = Color(0xFFDA251D);
  static const star = Color(0xFFFFCD00);
  static const teal = Color(0xFF2BB7B3);
  static const mintTop = Color(0xFFD6F5E3);
  static const mintBottom = Color(0xFFEFFBF4);

  static const _fontFallback = <String>[
    'Noto Sans',
    'Noto Sans KR',
    'Segoe UI',
    'Malgun Gothic',
  ];

  /// 몽환 화면용 serif 패밀리(타이틀). 번들 폰트 없이 시스템 serif로 폴백.
  static const serifFallback = <String>[
    'Georgia',
    'Times New Roman',
    'Noto Serif KR',
    'serif',
  ];

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: aurora,
      brightness: Brightness.dark,
    ).copyWith(
      secondary: auroraCyan,
      tertiary: auroraPink,
      surface: spaceMid,
    );
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: spaceTop,
      fontFamilyFallback: _fontFallback,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
    );
  }

  static ThemeData light() => dark();

  // ── 공용 그라데이션 ──────────────────────────
  static const spaceGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [spaceTop, spaceMid, spaceBottom],
    stops: [0.0, 0.55, 1.0],
  );

  static const skyGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [skyTop, skyMid, skyBottom],
    stops: [0.0, 0.55, 1.0],
  );

  // 밝은 보라 배경 (캐릭터/메인/스킬트리/여정 화면)
  static const purpleGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF3A2A86), Color(0xFF5B3FB5), Color(0xFF8A6BF0)],
    stops: [0.0, 0.55, 1.0],
  );
}
