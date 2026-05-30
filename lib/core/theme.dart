import 'package:flutter/material.dart';

/// 베트남어유니버스 — 호치민시티 테마.
/// 베트남 국기 빨강 + 별 노랑, 호치민 스카이라인의 청록/민트 포인트.
class AppTheme {
  // 베트남 국기 빨강 — 메인 브랜드 컬러
  static const brand = Color(0xFFDA251D);
  // 국기 별 노랑 — 강조/포인트
  static const star = Color(0xFFFFCD00);
  // 호치민 스카이라인(비텍스코 타워) 청록 — 보조 포인트
  static const teal = Color(0xFF2BB7B3);

  // 홈 배경 그라데이션 (민트그린 → 연한 민트)
  static const mintTop = Color(0xFFD6F5E3);
  static const mintBottom = Color(0xFFEFFBF4);

  static const _fontFallback = <String>[
    'Noto Sans',
    'Noto Sans KR',
    'Segoe UI',
    'Malgun Gothic',
  ];

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: brand,
      brightness: Brightness.light,
    ).copyWith(secondary: teal, tertiary: star);
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFFAFAFA),
      fontFamilyFallback: _fontFallback,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: brand,
      brightness: Brightness.dark,
    ).copyWith(secondary: teal, tertiary: star);
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamilyFallback: _fontFallback,
    );
  }
}
