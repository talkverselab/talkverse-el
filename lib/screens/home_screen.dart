import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'alphabet_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppTheme.mintTop, AppTheme.mintBottom],
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: const [
            _Header(),
            SizedBox(height: 20),
            _SkylineBanner(),
            SizedBox(height: 24),
            _SectionTitle('학습 시작하기'),
            SizedBox(height: 12),
            _FeatureGrid(),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Xin chào! 👋',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.brand,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                '오늘도 베트남어(남부) 한 걸음',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.black54,
                    ),
              ),
            ],
          ),
        ),
        CircleAvatar(
          radius: 22,
          backgroundColor: AppTheme.star,
          child: const Text('⭐', style: TextStyle(fontSize: 20)),
        ),
      ],
    );
  }
}

/// 호치민시티 스카이라인 느낌의 배너 (이미지 확보 전 임시 플랫 일러스트).
class _SkylineBanner extends StatelessWidget {
  const _SkylineBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 140,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.teal, AppTheme.mintTop],
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.teal.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          const Positioned(
            left: 20,
            top: 18,
            child: Text(
              'HO CHI MINH CITY',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
                color: Colors.white,
              ),
            ),
          ),
          Positioned(
            left: 20,
            top: 46,
            child: Text(
              'Thành phố Hồ Chí Minh',
              style: TextStyle(
                fontSize: 13,
                color: Colors.white.withValues(alpha: 0.9),
              ),
            ),
          ),
          const Positioned(
            right: 16,
            bottom: 12,
            child: Text('🏙️', style: TextStyle(fontSize: 56)),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
    );
  }
}

class _FeatureGrid extends StatelessWidget {
  const _FeatureGrid();

  static const _features = <_Feature>[
    _Feature('알파벳', Icons.abc_rounded, AppTheme.star, route: 'alphabet'),
    _Feature('회화', Icons.forum_rounded, AppTheme.brand),
    _Feature('단어장', Icons.style_rounded, AppTheme.teal),
    _Feature('발음·성조', Icons.graphic_eq_rounded, Color(0xFFE8862E)),
    _Feature('내 학습', Icons.insights_rounded, Color(0xFF7B61FF)),
  ];

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: [for (final f in _features) _FeatureCard(feature: f)],
    );
  }
}

class _Feature {
  final String label;
  final IconData icon;
  final Color color;
  final String? route; // 연결된 화면이 있으면 라우트 키, 없으면 준비중
  const _Feature(this.label, this.icon, this.color, {this.route});
}

class _FeatureCard extends StatelessWidget {
  final _Feature feature;
  const _FeatureCard({required this.feature});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      elevation: 1,
      shadowColor: Colors.black12,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          if (feature.route == 'alphabet') {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const AlphabetScreen(),
              ),
            );
            return;
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${feature.label} — 준비 중'),
              duration: const Duration(milliseconds: 900),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: feature.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(feature.icon, color: feature.color, size: 26),
              ),
              Text(
                feature.label,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
