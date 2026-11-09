import 'package:flutter/material.dart';
import 'embed_env.dart';

/// talkverse.uk 톤(2026-10-26) — 흰 바탕 + 남색 글자 + 인디고 포인트 하나.
/// 이름(ink·washed·paper…)은 옛 Daydream 종이톤에서 온 것이라 화면 코드가 그대로 쓰고,
/// 값만 사이트 토큰(`--ink`·`--body`·`--muted`·`--line`·`--soft`·`--accent`)에 맞췄다.
class AppTheme {
  // ── 잉크 · 종이 ──────────────────────────────
  static const ink = Color(0xFF0A2540); // `--ink` 제목·주요 글자·주요 버튼
  static const ink2 = Color(0xFF425466); // `--body` 본문
  static const muted = Color(0xFF6B7C93); // `--muted` 보조 글자
  static const line = Color(0xFFE6EBF1); // `--line` 구분선·카드 테두리
  static const washed = Color(0xFFFFFFFF); // 화면 바탕(흰색)
  static const paper = Color(0xFFFFFFFF); // 카드 바탕
  static const card = Color(0xFFF6F9FC); // `--soft` 옅은 바탕(칩·입력칸)

  // ── 강조 ─────────────────────────────────────
  static const accent = Color(0xFF635BFF); // `--accent` 버튼·강조
  static const accentInk = Color(0xFF4B44D6); // `--accent-ink` 눌림·진한 강조
  static const accentGradient = LinearGradient(
    colors: [Color(0xFF00B3FF), Color(0xFF635BFF)], // 강조선: 하늘색 → 인디고
  );

  /// 베트남어 카드색 — talkverse.uk 언어 카드의 `--c`(언어 배지 한 곳에만).
  static const langVi = Color(0xFF2FB37F);

  // ── 파스텔 (아이콘 타일·하이라이트) — 사이트 메시 색을 옅게 ──
  static const sky = Color(0xFFD6F4FF); // 하늘 #8fe3ff
  static const blue = Color(0xFFDCE8FF);
  static const green = Color(0xFFD5F2E6); // 베트남어 카드색 계열
  static const green2 = Color(0xFFE4F7EE);
  static const orange = Color(0xFFFFE9CC); // 복숭아 #ffd39b
  static const orange2 = Color(0xFFFFD39B);
  static const purple = Color(0xFFE4E2FF); // 라벤더 #a9a4ff
  static const pink = Color(0xFFFBE0F4); // 분홍 #f5b8e6

  // ── 라운드 ───────────────────────────────────
  static const rSm = 6.0;
  static const rMd = 8.0;
  static const rLg = 14.0;
  static const rXl = 18.0;

  /// 제목·본문 = Be Vietnam Pro(베트남어 전용 설계, 2026-11-02). 한국어는 폴백(Noto)이 처리.
  static String get fontFamily => fontName('BeVietnamPro');

  /// 모노 강조(키커·카운트·칩) = Source Code Pro.
  static String get mono => fontName('SourceCodePro');

  static const _fontFallback = <String>[
    'Noto Sans KR',
    'Noto Sans',
    'Segoe UI',
    'Malgun Gothic',
  ];

  /// 모노 라벨 스타일 헬퍼(en .kicker/.domain-chip/.sec span 톤).
  static TextStyle monoLabel({
    double size = 11,
    Color color = muted,
    FontWeight weight = FontWeight.w600,
    double spacing = 0.3,
  }) =>
      TextStyle(
        fontFamily: mono,
        fontFamilyFallback: _fontFallback,
        fontSize: size,
        color: color,
        fontWeight: weight,
        letterSpacing: spacing,
      );

  /// 카드 그림자 — 사이트 `0 2px 5px -1px rgba(50,50,93,.1), 0 1px 3px -1px rgba(0,0,0,.1)`.
  static List<BoxShadow> get shadow => const [
        BoxShadow(
            color: Color(0x1A32325D),
            blurRadius: 5,
            spreadRadius: -1,
            offset: Offset(0, 2)),
        BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 3,
            spreadRadius: -1,
            offset: Offset(0, 1)),
      ];

  /// 떠 있는 카드 그림자.
  static List<BoxShadow> get shadowLg => const [
        BoxShadow(
            color: Color(0x2932325D),
            blurRadius: 30,
            spreadRadius: -6,
            offset: Offset(0, 12)),
      ];

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: Brightness.light,
    ).copyWith(
      primary: accent,
      onPrimary: Colors.white,
      secondary: ink,
      onSecondary: Colors.white,
      surface: washed,
      onSurface: ink,
      onSurfaceVariant: ink2,
      outline: muted,
      outlineVariant: line,
      surfaceTint: Colors.transparent,
    );
    final base = ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: washed,
      fontFamily: fontFamily,
      fontFamilyFallback: _fontFallback,
      splashFactory: InkSparkle.splashFactory,
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(bodyColor: ink2, displayColor: ink),
      appBarTheme: AppBarTheme(
        backgroundColor: washed,
        surfaceTintColor: Colors.transparent,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        shape: Border(bottom: BorderSide(color: line, width: 1)),
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: _fontFallback,
          color: ink,
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: paper,
        shadowColor: const Color(0x1A32325D),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(rLg),
          side: const BorderSide(color: line),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: washed,
        surfaceTintColor: Colors.transparent,
        indicatorColor: const Color(0xFFEFEEFE),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            color: selected ? accent : muted,
            fontSize: 11,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(color: selected ? accent : muted, size: 24);
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: Colors.white,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: const BorderSide(color: line),
          shape: const StadiumBorder(),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: accent),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: card,
        selectedColor: accent,
        side: const BorderSide(color: line),
        shape: const StadiumBorder(),
        labelStyle: const TextStyle(
            color: ink, fontSize: 13, fontWeight: FontWeight.w600),
        secondaryLabelStyle: const TextStyle(
            color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
        showCheckmark: false,
      ),
      dividerTheme: const DividerThemeData(color: line, thickness: 1),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: accent,
        linearTrackColor: line,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ink,
        contentTextStyle: const TextStyle(
            color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
        shape: const StadiumBorder(),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
