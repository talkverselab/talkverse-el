import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../core/app_prefs.dart';
import '../core/embed_env.dart';
import '../core/platform.dart';
import '../core/speech_service.dart';
import '../core/theme.dart';
import '../data/models/alphabet.dart';
import '../data/repositories/alphabet_repository.dart';
import '../widgets/articulation_painter.dart';

/// 글자와 발음 — 가르치는 차례대로 카드로(사용자 2026-12-02).
/// 차례: ① 모양이 다른 글자(영어에 없는 7자) → ② 소리가 다른 글자(모양은 같고 소리가 다름) → ③ 비슷한 글자 → ④ 끝소리 → ⑤ 성조.
/// 틀은 옛 아랍어 앱 「사알투무니하」 화면: 맨 위 글자 띠에서 고르면 아래 본문 전체가 그 글자로 바뀌고 바로 소리가 난다. 본문 아래 입 단면·모음 위치 그림은 미얀마어 앱 「글자와 발음」에서 옮겨 옴.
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
  'retroflex': '말아 올린 혀끝 + 입천장 앞',
  'palatal': '혓바닥 + 센입천장',
  'velar': '혀 뒤 + 여린입천장',
  'glottal': '목청',
};
const _placeArtic = {
  'bilabial': Artic.lips,
  'labiodental': Artic.teeth,
  'alveolar': Artic.alveolar,
  'retroflex': Artic.palate,
  'palatal': Artic.palate,
  'velar': Artic.velum,
  'glottal': Artic.glottis,
};
// 모음 칸 → 모음 위치 그림의 자리
const _vowelSpot = {
  'v_a': 'a', 'v_aw': 'a', 'v_aa': 'ə', 'v_e': 'ɛ', 'v_ee': 'e', 'v_i': 'i', 'v_y': 'i',
  'v_o': 'ɔ', 'v_oo': 'o', 'v_ow': 'ɤ', 'v_u': 'u', 'v_uw': 'ɯ',
};

class _AlphabetScreenState extends State<AlphabetScreen> {
  final _future = AlphabetRepository.instance.sounds();
  AudioPlayer? _player; // 처음 소리를 낼 때 만든다
  int _step = 1;
  bool _south = AppPrefs.isSouth;
  String? _sel; // 글자 띠에서 고른 칸(없으면 그 차례의 첫 글자)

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(title: const Text('글자와 발음', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.4))),
      body: FutureBuilder<(List<(String, String)>, List<SoundUnit>)>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) {
            return Center(child: snap.hasError ? Text('데이터를 불러오지 못했어요\n${snap.error}') : const CircularProgressIndicator());
          }
          final units = snap.data!.$2;
          final steps = AlphabetRepository.instance.steps;
          final list = units.where((u) => u.step == _step).toList();
          final lead = steps.where((s) => s.$1 == _step).map((s) => s.$3).firstOrNull ?? '';
          final u = list.firstWhere((x) => x.key == _sel, orElse: () => list.first);
          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    for (final (id, label, _) in steps)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          key: ValueKey('alpha-step-$id'),
                          label: Text('$id. $label'),
                          selected: _step == id,
                          showCheckmark: false,
                          onSelected: (_) => setState(() {
                            _step = id;
                            _sel = null;
                          }),
                        ),
                      ),
                  ]),
                ),
                const SizedBox(height: 6),
                Text(lead, style: const TextStyle(fontSize: 12.5, color: AppTheme.ink2, height: 1.5)),
              ]),
            ),
            // 글자 띠 — 고르면 아래 본문이 그 글자로 바뀌고 바로 소리가 난다
            SizedBox(
              height: 76,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final x = list[i];
                  final on = x.key == u.key;
                  return InkWell(
                    key: ValueKey('alpha-pick-${x.key}'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      setState(() => _sel = x.key);
                      _play(x);
                    },
                    child: Container(
                      width: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: on ? AppTheme.accent : AppTheme.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: on ? AppTheme.accent : AppTheme.line),
                      ),
                      child: FittedBox(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(x.glyph, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: on ? Colors.white : AppTheme.ink)),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 20 + bottomInset(context)),
                children: [
                  SegmentedButton<bool>(
                    segments: const [ButtonSegment(value: true, label: Text('남부 발음')), ButtonSegment(value: false, label: Text('북부 발음'))],
                    selected: {_south},
                    showSelectedIcon: false,
                    onSelectionChanged: (s) {
                      setState(() => _south = s.first);
                      _play(u);
                    },
                  ),
                  const SizedBox(height: 12),
                  _card(u),
                ],
              ),
            ),
          ]);
        },
      ),
    );
  }

  Widget _card(SoundUnit u) {
    final vowel = u.place == 'vowel';
    final artic = _placeArtic[u.place];
    return Container(
      key: ValueKey('alpha-card-${u.key}'),
      decoration: BoxDecoration(
        color: AppTheme.paper,
        borderRadius: BorderRadius.circular(AppTheme.rLg),
        border: Border.all(color: AppTheme.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.rLg),
        onTap: () => _play(u),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 64),
                child: Text(u.glyph, style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w900, color: AppTheme.ink, height: 1.1)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${u.example}  ·  ${u.exampleKo}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.ink)),
                  const SizedBox(height: 2),
                  Text(
                    u.group == 'tone' ? '성조 ${u.name} · ${u.koSim}' : '한글로 ${u.koSim}   [${u.ipa(_south)}]',
                    style: const TextStyle(fontSize: 13, color: AppTheme.ink2),
                  ),
                ]),
              ),
              IconButton.filledTonal(onPressed: () => _play(u), icon: const Icon(Icons.volume_up_rounded), tooltip: '다시 듣기'),
            ]),
            if (u.why.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(color: AppTheme.purple.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(AppTheme.rMd)),
                child: Text(u.why, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppTheme.accentInk, height: 1.45)),
              ),
            ],
            const SizedBox(height: 8),
            Text(u.koDiff, style: const TextStyle(fontSize: 13.5, color: AppTheme.ink2, height: 1.55)),
            if (u.dialect.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('남북 차이: ${u.dialect}', style: const TextStyle(fontSize: 12.5, color: AppTheme.muted, height: 1.5)),
              ),
            if (artic != null || vowel) ...[
              const SizedBox(height: 14),
              const Divider(height: 1, color: AppTheme.line),
              const SizedBox(height: 12),
              Text(vowel ? '혀의 자리' : '소리 나는 곳 · ${_placeKo[u.place]}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppTheme.muted)),
              const SizedBox(height: 6),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 300),
                  child: vowel ? VowelChart(vowel: _vowelSpot[u.key] ?? 'a', color: AppTheme.accent) : MouthSection(place: artic!, color: AppTheme.accent),
                ),
              ),
              const SizedBox(height: 6),
              Center(child: Text('IPA  남부 [${u.ipaS}] · 북부 [${u.ipaN}]', style: TextStyle(fontSize: 13, color: AppTheme.ink2, fontFamily: AppTheme.mono))),
            ],
          ]),
        ),
      ),
    );
  }
}
