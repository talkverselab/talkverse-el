import 'dart:convert';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../services/script_sync.dart';

/// 앱 소개 — 이 앱의 뼈대인 절벽구간과 다섯 단계(L0~L4)의 뜻을 설명한다(2026-12-02 확정 기준).
/// 글과 숫자는 `assets/data/cliff/levels_vi.json`(tools/freq/build_cliff_app_vi.py) — 서버 원고로도 받아 새 빌드 없이 고친다.
/// 넓은 화면은 왼쪽 레일 맨 아래, 폰은 프로필 → 정보. 말뭉치 제공처·작품 이름은 적지 않는다.
class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

const _levelColors = [Color(0xFFE5484D), Color(0xFFC79A00), AppTheme.langVi, Color(0xFF3B82C4), Color(0xFF7A55B8)];

class _AboutScreenState extends State<AboutScreen> {
  late final Future<Map<String, dynamic>> _doc =
      ScriptSync.instance.load('cliff/levels_vi.json').then((s) => jsonDecode(s) as Map<String, dynamic>);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(
        backgroundColor: AppTheme.washed,
        foregroundColor: AppTheme.ink,
        elevation: 0,
        title: const Text('앱 소개', style: TextStyle(color: AppTheme.ink, fontSize: 16, fontWeight: FontWeight.w800)),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _doc,
        builder: (context, snap) {
          final d = snap.data;
          if (d == null) {
            return snap.hasError
                ? const Center(child: Text('소개 글을 불러오지 못했습니다.', style: TextStyle(color: AppTheme.muted)))
                : const Center(child: CircularProgressIndicator(color: AppTheme.accent));
          }
          final levels = (d['levels'] as List).cast<Map<String, dynamic>>();
          return ListView(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + MediaQuery.paddingOf(context).bottom),
            children: [
              _Lead(d['lead'] as String),
              const SizedBox(height: 20),
              const _H('1. 다섯 단계'),
              for (var i = 0; i < levels.length; i++) _LevelCard(levels[i], _levelColors[i % _levelColors.length]),
              const SizedBox(height: 12),
              const _H('2. 절벽구간'),
              _CliffTable(levels, d['cap'] as int),
              const SizedBox(height: 18),
              const _H('3. 어떻게 나눴나'),
              for (final t in (d['method'] as List)) _P(t as String),
              const SizedBox(height: 18),
              const _H('4. 앱에서 쓰는 곳'),
              for (final t in (d['use'] as List)) _P(t as String),
            ],
          );
        },
      ),
    );
  }
}

class _Lead extends StatelessWidget {
  final String text;
  const _Lead(this.text);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.card,
          border: Border.all(color: AppTheme.line),
          borderRadius: BorderRadius.circular(AppTheme.rMd),
        ),
        child: Text(text, style: const TextStyle(color: AppTheme.ink, fontSize: 14, height: 1.6)),
      );
}

class _H extends StatelessWidget {
  final String text;
  const _H(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(color: AppTheme.ink, fontSize: 16, fontWeight: FontWeight.w800)),
      );
}

class _P extends StatelessWidget {
  final String text;
  const _P(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(color: AppTheme.ink2, fontSize: 13, height: 1.55)),
      );
}

String _n(int v) => v.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');

/// 단계 카드: 이름표 · 뜻 · 형식 · 어떤 낱말인가 · 보기.
class _LevelCard extends StatelessWidget {
  final Map<String, dynamic> lv;
  final Color color;
  const _LevelCard(this.lv, this.color);

  @override
  Widget build(BuildContext context) => Container(
        key: ValueKey('about-level-${lv['key']}'),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.paper,
          border: Border.all(color: AppTheme.line),
          borderRadius: BorderRadius.circular(AppTheme.rMd),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(AppTheme.rSm)),
              child: Text(lv['key'] as String, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(lv['meaning'] as String,
                  style: const TextStyle(color: AppTheme.ink, fontSize: 14.5, fontWeight: FontWeight.w800, height: 1.35)),
            ),
          ]),
          const SizedBox(height: 8),
          Text(lv['form'] as String, style: const TextStyle(color: AppTheme.accentInk, fontSize: 12.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(lv['feature'] as String, style: const TextStyle(color: AppTheme.ink2, fontSize: 13, height: 1.5)),
          const SizedBox(height: 6),
          Text(lv['examples'] as String, style: const TextStyle(color: AppTheme.muted, fontSize: 12.5, height: 1.4)),
        ]),
      );
}

/// 구간표: 단계 · 순위 범위 · 낱말 수 · 누적 %.
class _CliffTable extends StatelessWidget {
  final List<Map<String, dynamic>> levels;
  final int cap;
  const _CliffTable(this.levels, this.cap);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(border: Border.all(color: AppTheme.line), borderRadius: BorderRadius.circular(AppTheme.rMd)),
      child: Column(children: [
        for (final lv in levels)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(children: [
              SizedBox(
                  width: 34,
                  child: Text(lv['key'] as String, style: const TextStyle(color: AppTheme.ink, fontSize: 12, fontWeight: FontWeight.w800))),
              Expanded(
                  child: Text('${_n(lv['from'] as int)}-${_n(lv['to'] as int)}위',
                      style: const TextStyle(color: AppTheme.ink, fontSize: 13, fontWeight: FontWeight.w700))),
              SizedBox(
                  width: 72,
                  child: Text('${_n(lv['words'] as int)}개',
                      textAlign: TextAlign.right, style: const TextStyle(color: AppTheme.ink2, fontSize: 12))),
              SizedBox(
                  width: 84,
                  child: Text('누적 ${lv['cum']}%',
                      textAlign: TextAlign.right,
                      style: const TextStyle(color: AppTheme.ink, fontSize: 12, fontWeight: FontWeight.w700))),
            ]),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
          child: Text('누적은 그 단계까지 익히면 대화에서 아는 낱말의 비율입니다. 학습 범위는 ${_n(cap)}개까지입니다.',
              style: const TextStyle(color: AppTheme.muted, fontSize: 11, height: 1.5)),
        ),
      ]),
    );
  }
}
