import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'word_freq_screen.dart';

/// 앱 소개 — 이 앱의 뼈대인 절벽구간을 설명한다(2026-11-07 공통 개편).
/// 넓은 화면은 왼쪽 레일 맨 아래, 폰은 프로필 → 정보. 말뭉치 제공처·작품 이름은 적지 않는다.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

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
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + MediaQuery.paddingOf(context).bottom),
        children: const [
          _Lead('베트남 남부 드라마 대사에서 자주 나오는 말은 아주 적습니다. 처음 89개 음절이 대사의 55%를 차지하고, '
              '362개면 80%입니다. 그 뒤로는 아무리 더 외워도 들리는 비율이 조금씩만 오릅니다. '
              '이 급한 경사를 「절벽」이라 부르고, 절벽이 끝나는 자리마다 구간(L0A·L0B·L1~L3)을 나눕니다.'),
          SizedBox(height: 18),
          _H('1. 단어 기준'),
          _CliffTable(),
          SizedBox(height: 18),
          _H('2. 산출 방식'),
          _P('말뭉치: 베트남 남부 드라마 대사 115편, 52만 토큰.'),
          _P('단위: 베트남어는 띄어 쓴 음절 하나를 1개로 셉니다. cà phê 는 cà 와 phê 두 개입니다.'),
          _P('빈도: 각 음절의 등장 횟수 ÷ 전체 등장 횟수. 가중치는 없습니다.'),
          _P('구간: 빈도순으로 누적해 55%·60%·70%·80%에 닿는 순위가 L0A·L0B·L1·L2 의 끝이고, 80% 밖은 L3 입니다. '
              '이 네 비율은 Talkverse 19개 언어 공통 기준입니다.'),
          SizedBox(height: 18),
          _H('3. 앱에서 쓰는 곳'),
          _P('절벽 단어: L0A→L3 순서로 20어씩 한 단원입니다. 「회화 단어 포함」을 누르면 이 앱의 회화에 나오는 말이 '
              '「회화」 구간으로 뒤에 붙습니다. 외래어와 비속어는 목록에서 뺐습니다.'),
        ],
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

/// 구간표: R1~R5 의 순위 범위 · 개수 · 누적 %.
class _CliffTable extends StatelessWidget {
  const _CliffTable();

  static const _pct = ['55%', '60%', '70%', '80%', '$kCapPct%'];

  @override
  Widget build(BuildContext context) {
    final ends = [...kCliffs, kWordCap];
    var prev = 0;
    final rows = <Widget>[];
    for (var i = 0; i < ends.length; i++) {
      rows.add(Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(children: [
          SizedBox(
              width: 40,
              child: Text(kCliffNames[i], style: const TextStyle(color: AppTheme.ink, fontSize: 12, fontWeight: FontWeight.w800))),
          Expanded(
              child: Text('${prev + 1}-${ends[i]}',
                  style: const TextStyle(color: AppTheme.ink, fontSize: 13, fontWeight: FontWeight.w700))),
          SizedBox(
              width: 64,
              child: Text('${ends[i] - prev}음절',
                  textAlign: TextAlign.right, style: const TextStyle(color: AppTheme.ink2, fontSize: 12))),
          SizedBox(
              width: 76,
              child: Text('누적 ${_pct[i]}',
                  textAlign: TextAlign.right,
                  style: const TextStyle(color: AppTheme.ink, fontSize: 12, fontWeight: FontWeight.w700))),
        ]),
      ));
      prev = ends[i];
    }
    return Container(
      decoration: BoxDecoration(border: Border.all(color: AppTheme.line), borderRadius: BorderRadius.circular(AppTheme.rMd)),
      child: Column(children: [
        ...rows,
        const Padding(
          padding: EdgeInsets.fromLTRB(12, 2, 12, 12),
          child: Text('L3 은 2,000위에서 끊습니다.', style: TextStyle(color: AppTheme.muted, fontSize: 11, height: 1.5)),
        ),
      ]),
    );
  }
}
