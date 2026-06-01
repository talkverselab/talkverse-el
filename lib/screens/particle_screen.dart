import 'package:flutter/material.dart';

import '../core/app_prefs.dart';
import '../core/theme.dart';
import '../data/models/particle.dart';
import '../data/repositories/particle_repository.dart';
import '../widgets/dream_sky.dart';
import '../widgets/speak_button.dart';

/// 어감종결사 학습 화면 (문법 2). 남부 기준.
/// 종결사 = 말끝에 붙어 '느낌'을 바꾸는 조각. 이모지로 어감을 시각화.
class ParticleScreen extends StatelessWidget {
  const ParticleScreen({super.key});

  static const _south = Color(0xFF2BB7B3); // 남부 태그색(청록)

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SizedBox.expand(
        child: DreamSky(
          child: SafeArea(
            child: Column(
              children: [
                _bar(context),
                _intro(),
                Expanded(
                  child: FutureBuilder<List<Particle>>(
                    future: ParticleRepository.instance.load(),
                    builder: (context, snap) {
                      if (!snap.hasData) {
                        return const Center(
                            child: CircularProgressIndicator());
                      }
                      // 공통 + 선택한 방언(region 열)만 참조.
                      final region = AppPrefs.regionKey;
                      final items = snap.data!
                          .where((p) =>
                              p.region == 'common' || p.region == region)
                          .toList();
                      return ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                        itemCount: items.length,
                        itemBuilder: (context, i) =>
                            _ParticleCard(p: items[i], southColor: _south),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.close_rounded, color: AppTheme.spaceTop),
          ),
          const Spacer(),
          const Text('어감 종결사',
              style: TextStyle(
                  color: AppTheme.spaceTop,
                  fontSize: 18,
                  fontWeight: FontWeight.w800)),
          const Spacer(),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _intro() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 2, 22, 10),
      child: Text(
        '말끝에 붙어 \'느낌\'을 바꾸는 조각 (${AppPrefs.label}). 이모지로 어감을 기억하세요.',
        style: const TextStyle(color: Colors.black54, fontSize: 13),
      ),
    );
  }
}

class _ParticleCard extends StatelessWidget {
  final Particle p;
  final Color southColor;
  const _ParticleCard({required this.p, required this.southColor});

  @override
  Widget build(BuildContext context) {
    final tagColor = p.isSouth ? southColor : Colors.black38;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 이모지 배지
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tagColor.withValues(alpha: 0.14),
                ),
                child: Text(p.emoji, style: const TextStyle(fontSize: 26)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(p.particle,
                            style: const TextStyle(
                                color: AppTheme.spaceTop,
                                fontSize: 24,
                                fontWeight: FontWeight.w900)),
                        const SizedBox(width: 8),
                        _tag(p.regionLabel, tagColor),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(p.nuance,
                        style: const TextStyle(
                            color: Colors.black87,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // 한국어 말끝
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.gold.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('한국어  ',
                    style: TextStyle(
                        color: Color(0xFF9A6A12),
                        fontSize: 12,
                        fontWeight: FontWeight.w800)),
                Expanded(
                  child: Text(p.ko,
                      style: const TextStyle(
                          color: Color(0xFF7A5410),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // 예문
          for (final ex in p.examples)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SpeakButton(ex.vi, size: 28),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(ex.vi,
                        style: const TextStyle(
                            color: AppTheme.spaceTop,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700)),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text('→',
                        style: TextStyle(color: Colors.black26, fontSize: 13)),
                  ),
                  Expanded(
                    child: Text(ex.ko,
                        style: const TextStyle(
                            color: Colors.black54, fontSize: 13.5)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _tag(String text, Color c) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(text,
          style: TextStyle(
              color: c == Colors.black38 ? Colors.black54 : c,
              fontSize: 11,
              fontWeight: FontWeight.w800)),
    );
  }
}
