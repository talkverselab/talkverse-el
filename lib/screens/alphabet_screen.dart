import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/app_prefs.dart';
import '../core/embed_env.dart';
import '../core/speech_service.dart';
import '../core/theme.dart';
import '../data/models/alphabet.dart';
import '../data/repositories/alphabet_repository.dart';
import '../widgets/articulation_painter.dart';

/// 글자와 발음 — 가르치는 차례대로 카드로(사용자 2026-12-02).
/// 차례: ① 모양이 다른 글자(영어에 없는 7자) → ② 소리가 다른 글자(모양은 같고 소리가 다름) → ③ 비슷한 글자 → ④ 끝소리 → ⑤ 성조.
/// 틀은 옛 아랍어 앱 「사알투무니하」 화면 그대로: ① 맨 위 글자 띠(56폭 칸 한 줄, 고르면 바로 소리) ② 머리 칸(글자 · 이름 + 읽는 법 + 스피커)
/// ③ 네 칸(윗줄 셋 + 아랫줄 넓게·강조) ④ 전구 카드(짧은 점 목록) ⑤ 맨 아래 고정 한 줄. 그 사이 입 단면·모음 위치 그림은 미얀마어 앱 「글자와 발음」에서 옮겨 옴.
/// 예시 낱말은 절벽 L0·L1 낱말. 소리 = 「소리 이름 + 예시」.
class AlphabetScreen extends StatefulWidget {
  const AlphabetScreen({super.key});

  /// 테스트에서 소리 재생을 끈다(소리 플러그인이 없음).
  @visibleForTesting
  static bool muted = false;
  @override
  State<AlphabetScreen> createState() => _AlphabetScreenState();
}

const _placeKo = {
  'bilabial': '두 입술',
  'labiodental': '아랫입술 + 윗니',
  'alveolar': '혀끝 + 윗잇몸',
  'retroflex': '말아 올린 혀끝 + 잇몸 뒤',
  'palatal': '혓바닥 + 센입천장',
  'velar': '혀 뒤 + 여린입천장',
  'glottal': '목청',
};
const _placeArtic = {
  'bilabial': Artic.lips,
  'labiodental': Artic.teeth,
  'alveolar': Artic.alveolar,
  'retroflex': Artic.retroflex,
  'palatal': Artic.palate,
  'velar': Artic.velum,
  'glottal': Artic.glottis,
};
// 발음(IPA) → 입 단면 그림(assets/images/sagittal/<이름>.svg — 혀·입술 모양이 그 소리대로 그려진 CC0 조음도).
const _sagittal = {
  'ɓ': 'b', 'm': 'm', 'p': 'p', 'f': 'f', 'v': 'v', 'ɗ': 'd', 't': 't', 'tʰ': 't', 'n': 'n', 'l': 'd',
  's': 's_laminal', 'z': 'z_laminal', 'ʂ': 'sh_apical', 'ʈ': 'retroflex', 'ɹ': 'retroflex',
  'c': 'c', 'tɕ': 'c', 'ɲ': 'nj', 'j': 'j_fric', 'k': 'k', 'ɣ': 'g', 'x': 'x', 'ŋ': 'ng', 'w': 'u', 'kw': 'k', 'h': 'neutral',
};
// 모음 칸 → 모음 위치 그림의 자리
const _vowelSpot = {
  'v_a': 'a', 'v_aw': 'a', 'v_aa': 'ə', 'v_e': 'ɛ', 'v_ee': 'e', 'v_i': 'i', 'v_y': 'i',
  'v_o': 'ɔ', 'v_oo': 'o', 'v_ow': 'ɤ', 'v_u': 'u', 'v_uw': 'ɯ',
};

class _AlphabetScreenState extends State<AlphabetScreen> {
  final _future = AlphabetRepository.instance.sounds();
  AudioPlayer? _player; // 처음 소리를 낼 때 만든다
  int _step = 1; // 1 모양이 다른 글자 · 2 소리가 다른 글자 · 3 나머지
  int _i = 0; // 그 단계의 글자 띠에서 고른 칸
  bool _south = AppPrefs.isSouth;

  @override
  void dispose() {
    _player?.dispose();
    super.dispose();
  }

  Future<void> _play(SoundUnit u) async {
    if (AlphabetScreen.muted) return;
    try {
      final p = _player ??= (AudioPlayer()..audioCache = AudioCache(prefix: audioPrefix));
      await p.stop();
      await p.play(AssetSource(u.audio(_south)));
    } catch (_) {
      SpeechService.instance.speak(u.example); // 소리 파일이 없으면 기기 음성
    }
  }

  /// 예시 낱말 하나를 읽는다.
  Future<void> _say(SoundWord w) async {
    if (AlphabetScreen.muted) return;
    try {
      final p = _player ??= (AudioPlayer()..audioCache = AudioCache(prefix: audioPrefix));
      await p.stop();
      await p.play(AssetSource(w.audio(_south)));
    } catch (_) {
      SpeechService.instance.speak(w.w);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.card,
      appBar: AppBar(
        title: const Text('글자와 발음', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.4)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: SegmentedButton<bool>(
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
              segments: const [ButtonSegment(value: true, label: Text('남부')), ButtonSegment(value: false, label: Text('북부'))],
              selected: {_south},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _south = s.first),
            ),
          ),
        ],
      ),
      body: FutureBuilder<(List<(String, String)>, List<SoundUnit>)>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) {
            return Center(child: snap.hasError ? Text('데이터를 불러오지 못했어요\n${snap.error}') : const CircularProgressIndicator());
          }
          // 남부는 hỏi 와 ngã 가 같은 소리라 성조가 다섯 — ngã 칸을 띠에서 뺀다
          final units = snap.data!.$2.where((x) => x.step == _step && !(_south && x.key == 't_nga')).toList();
          final u = units[_i.clamp(0, units.length - 1)];
          final step = AlphabetRepository.instance.steps.where((s) => s.$1 == u.step).firstOrNull;
          return SafeArea(
            top: false,
            child: Column(children: [
              Container(
                color: AppTheme.paper,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(children: [
                  for (final (id, label, _) in AlphabetRepository.instance.steps)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: InkWell(
                          key: ValueKey('alpha-step-$id'),
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => setState(() {
                            _step = id;
                            _i = 0;
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                            decoration: BoxDecoration(
                              color: _step == id ? AppTheme.accent.withValues(alpha: 0.1) : AppTheme.card,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: _step == id ? AppTheme.accent : AppTheme.line, width: _step == id ? 1.6 : 1),
                            ),
                            child: Column(children: [
                              Text('$id단계', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: _step == id ? AppTheme.accentInk : AppTheme.muted)),
                              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _step == id ? AppTheme.accentInk : AppTheme.ink2)),
                            ]),
                          ),
                        ),
                      ),
                    ),
                ]),
              ),
              _letterBar(units), // 1. 글자 띠 — 고르면 바로 소리
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
                  children: [
                    _header(u, step?.$1, step?.$2), // 2. 글자 · 이름 + 읽는 법 + 스피커
                    const SizedBox(height: 12),
                    _cells(u), // 3. 네 칸
                    const SizedBox(height: 12),
                    if (u.examples.length > 1) ...[_examples(u), const SizedBox(height: 12)],
                    if (u.tones.isNotEmpty) ...[_tones(u), const SizedBox(height: 12)],
                    _usage(u), // 4. 읽는 법 카드
                    if (_placeArtic[u.placeOf(_south)] != null || u.place == 'vowel') ...[
                      const SizedBox(height: 12),
                      _picture(u), // 5. 소리 나는 곳 그림
                    ],
                  ],
                ),
              ),
              if ((step?.$3 ?? '').isNotEmpty) _note(step!.$3), // 맨 아래 고정 한 줄
            ]),
          );
        },
      ),
    );
  }

  Widget _letterBar(List<SoundUnit> units) => Container(
        height: 84,
        color: AppTheme.paper,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          itemCount: units.length,
          separatorBuilder: (_, i) => SizedBox(width: units[i].group != units[i + 1].group && _step == 3 ? 22 : 8), // 3단계는 글자·끝소리·성조 사이를 띄운다
          itemBuilder: (_, i) {
            final on = i == _i;
            return GestureDetector(
              key: ValueKey('alpha-pick-${units[i].key}'),
              onTap: () {
                setState(() => _i = i);
                _play(units[i]);
              },
              child: Container(
                width: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: on ? AppTheme.accent : AppTheme.paper,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.accent.withValues(alpha: on ? 1 : 0.35), width: on ? 2 : 1.2),
                ),
                child: FittedBox(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(units[i].glyph, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: on ? Colors.white : AppTheme.accent)),
                  ),
                ),
              ),
            );
          },
        ),
      );

  Widget _header(SoundUnit u, int? stepNo, String? stepName) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.accent.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.accent.withValues(alpha: 0.3), width: 1.2),
        ),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${u.glyph} · ${u.group == 'tone' ? '성조 ${u.name}' : u.group == 'final' ? '끝소리' : u.name}',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.accentInk)),
              const SizedBox(height: 2),
              Text('IPA [${u.ipa(_south)}] · ${_south ? '남부' : '북부'}',
                  style: TextStyle(fontSize: 12, color: AppTheme.ink2, fontFamily: AppTheme.mono)),
            ]),
          ),
          IconButton(icon: const Icon(Icons.volume_up_rounded), color: AppTheme.accent, tooltip: '발음 듣기', onPressed: () => _play(u)),
        ]),
      );

  /// 윗줄 셋(큰 글자·작은 글자·한글로) + 아랫줄 넓게(예시 낱말, 강조 테두리).
  Widget _cells(SoundUnit u) {
    const h = 104.0;
    final letter = u.group == 'vowel' || u.group == 'consonant' || u.group == 'digraph';
    final cap = u.glyph.isEmpty ? '' : u.glyph[0].toUpperCase() + u.glyph.substring(1);
    final ko = u.koSim.replaceAll(RegExp(r'^남부 |·.*$'), '');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: _cell(letter ? '큰 글자' : '글자', letter ? cap : u.glyph, h)),
        const SizedBox(width: 8),
        Expanded(child: _cell(letter ? '작은 글자' : '이름', letter ? u.glyph : u.name, h)),
        const SizedBox(width: 8),
        Expanded(child: _cell('한글로', ko, h, small: ko.length > 3)),
      ]),
      const SizedBox(height: 8),
      InkWell(
        key: const ValueKey('alpha-example'),
        borderRadius: BorderRadius.circular(14),
        onTap: () => u.examples.isEmpty ? _play(u) : _say(u.examples.first), // 예시 칸을 누르면 낱말을 읽어 준다
        child: _cell('예시 🔊', u.example, h, accent: true, sub: u.exampleKo),
      ),
    ]);
  }

  Widget _cell(String label, String text, double height, {bool accent = false, bool small = false, String? sub}) {
    final c = accent ? AppTheme.accent : AppTheme.muted;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppTheme.paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.withValues(alpha: accent ? 0.6 : 0.3), width: accent ? 2 : 1.2),
      ),
      child: Stack(children: [
        Positioned(top: 6, right: 8, child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c))),
        Center(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 14, 8, 4),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              FittedBox(child: Text(text, style: TextStyle(fontSize: small ? 24 : 40, fontWeight: FontWeight.bold, color: AppTheme.ink, height: 1.1))),
              if (sub != null) Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, color: AppTheme.ink2)),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _chip(SoundWord w, {String? label}) => InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _say(w),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppTheme.line)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (label != null) Text(label, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppTheme.accentInk)),
            Text(w.w, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.ink)),
            Text(w.ko, style: const TextStyle(fontSize: 11.5, color: AppTheme.ink2)),
          ]),
        ),
      );

  /// 그 글자가 든 낱말들(L0·L1 우선) — 누르면 읽어 준다.
  Widget _examples(SoundUnit u) => _box(Icons.volume_up_outlined, '예시 낱말 ${u.examples.length}개 · 누르면 읽어 줘요', [
        Wrap(spacing: 8, runSpacing: 8, children: [for (final w in u.examples) _chip(w)]),
      ]);

  /// 성조마다 한 낱말 — 남부는 다섯(hỏi = ngã), 북부는 여섯.
  Widget _tones(SoundUnit u) {
    const names = {'ngang': 'ngang', 'huyen': 'huyền', 'sac': 'sắc', 'hoi': 'hỏi', 'nga': 'ngã', 'nang': 'nặng'};
    final chips = <Widget>[];
    for (final k in names.keys) {
      final w = u.tones[k];
      if (_south && k == 'nga') continue; // 남부: ngã 는 hỏi 칸에 함께
      if (_south && k == 'hoi') {
        final n = u.tones['nga'];
        if (w != null) chips.add(_chip(w, label: 'hỏi = ngã'));
        if (n != null) chips.add(_chip(n, label: w == null ? 'hỏi = ngã' : '〃 (ngã)'));
        continue;
      }
      if (w != null) chips.add(_chip(w, label: names[k]));
    }
    return _box(Icons.graphic_eq, _south ? '성조별 예시 · 남부는 다섯 성조' : '성조별 예시 · 북부는 여섯 성조', [
      Wrap(spacing: 8, runSpacing: 8, children: chips),
    ]);
  }

  Widget _usage(SoundUnit u) {
    final lines = [if (u.why.isNotEmpty) u.why, u.koDiff, if (u.dialect.isNotEmpty) '남북 차이: ${u.dialect}'];
    return _box(Icons.lightbulb_outline, '이렇게 읽어요', [
      for (final l in lines)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('• ', style: TextStyle(fontSize: 13, color: AppTheme.ink)),
            Expanded(child: Text(l, style: TextStyle(fontSize: 13, height: 1.4, color: AppTheme.ink, fontWeight: l == u.why ? FontWeight.w700 : FontWeight.w400))),
          ]),
        ),
    ]);
  }

  Widget _picture(SoundUnit u) {
    final vowel = u.place == 'vowel';
    final place = u.placeOf(_south);
    final svg = _sagittal[u.ipa(_south)];
    return _box(Icons.place_outlined, vowel ? '혀의 자리' : '소리 나는 곳(${_south ? '남부' : '북부'}) · ${_placeKo[place]}', [
      Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: vowel || svg == null ? 300 : 240),
          child: vowel
              ? VowelChart(vowel: _vowelSpot[u.key] ?? 'a', color: AppTheme.accent)
              : svg != null
                  ? AspectRatio(
                      aspectRatio: 173 / 245,
                      child: SvgPicture.asset('assets/images/sagittal/$svg.svg', package: assetPackage, key: ValueKey('sagittal-$svg'), fit: BoxFit.contain),
                    )
                  : MouthSection(place: _placeArtic[place]!, color: AppTheme.accent),
        ),
      ),
      if (!vowel && svg != null)
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Center(child: Text('옆에서 본 얼굴 · 오른쪽이 입술', style: TextStyle(fontSize: 11.5, color: AppTheme.muted))),
        ),
      const SizedBox(height: 6),
      Center(child: Text('IPA  남부 [${u.ipaS}] · 북부 [${u.ipaN}]', style: TextStyle(fontSize: 13, color: AppTheme.ink2, fontFamily: AppTheme.mono))),
    ]);
  }

  Widget _box(IconData icon, String title, List<Widget> children) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.paper,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.accent.withValues(alpha: 0.25), width: 1.2),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, size: 16, color: AppTheme.accent),
            const SizedBox(width: 6),
            Expanded(child: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.accentInk))),
          ]),
          const SizedBox(height: 8),
          ...children,
        ]),
      );

  Widget _note(String text) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        color: AppTheme.orange.withValues(alpha: 0.6),
        child: Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, color: AppTheme.ink, fontWeight: FontWeight.w600, height: 1.4)),
      );
}
