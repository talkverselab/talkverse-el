import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../core/platform.dart';
import '../core/speech_service.dart';
import '../core/theme.dart';
import '../data/models/alphabet.dart';
import '../core/embed_env.dart';

/// 알파벳·발음 칸 탭 → 발음 상세 시트(일본어앱 `kana_sound_sheet.dart` 와 같은 틀, 2026-11-08).
/// 열리면 1초 뒤 자동 재생, 다시 듣기, 남부·북부 IPA, 조음 위치·모음 위치 그림, 한국어 화자 비교.
Future<void> showSoundSheet(BuildContext context, SoundUnit u, {required bool south}) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.paper,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _SoundSheet(u: u, south: south),
    );

const _placeKo = {
  'bilabial': '두 입술',
  'labiodental': '아랫입술 + 윗니',
  'alveolar': '혀끝 + 윗잇몸',
  'retroflex': '말아 올린 혀끝 + 입천장 앞',
  'palatal': '혓바닥 + 딱딱한 입천장',
  'velar': '혀 뒤 + 여린 입천장',
  'glottal': '목청',
};

class _SoundSheet extends StatefulWidget {
  final SoundUnit u;
  final bool south;
  const _SoundSheet({required this.u, required this.south});
  @override
  State<_SoundSheet> createState() => _SoundSheetState();
}

class _SoundSheetState extends State<_SoundSheet> {
  final _player = AudioPlayer()..audioCache = AudioCache(prefix: audioPrefix);
  Timer? _auto;
  late bool _south = widget.south;
  bool _showPic = false;

  @override
  void initState() {
    super.initState();
    _auto = Timer(const Duration(seconds: 1), _play);
  }

  @override
  void dispose() {
    _auto?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _play() async {
    try {
      await _player.stop();
      await _player.play(AssetSource(widget.u.audio(_south)));
    } catch (_) {
      SpeechService.instance.speak(widget.u.example); // 소리 파일이 없으면 기기 음성
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.u;
    final consonant = _placeKo.containsKey(u.place);
    final vowel = u.place == 'vowel';
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      builder: (context, scroll) => SafeArea(
        top: false,
        child: ListView(
          controller: scroll,
          padding: EdgeInsets.fromLTRB(20, 12, 20, 28 + bottomInset(context)),
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppTheme.line, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 14),
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Text(u.glyph, style: const TextStyle(fontSize: 52, fontWeight: FontWeight.w900, color: AppTheme.ink, height: 1.1)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (u.group != 'tone' && u.group != 'final') Text('이름: ${u.name}', style: const TextStyle(fontSize: 13, color: AppTheme.muted)),
                  if (u.group == 'tone') Text('성조: ${u.name}', style: const TextStyle(fontSize: 13, color: AppTheme.muted)),
                  Text('${u.example}  ·  ${u.exampleKo}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.ink)),
                ]),
              ),
              IconButton.filledTonal(onPressed: _play, icon: const Icon(Icons.volume_up_rounded), tooltip: '다시 듣기'),
            ]),
            const SizedBox(height: 14),
            SegmentedButton<bool>(
              segments: const [ButtonSegment(value: true, label: Text('남부 발음')), ButtonSegment(value: false, label: Text('북부 발음'))],
              selected: {_south},
              showSelectedIcon: false,
              onSelectionChanged: (s) {
                setState(() => _south = s.first);
                _play();
              },
            ),
            const SizedBox(height: 12),
            _box('IPA', [
              _ipaRow('남부', u.ipaS, _south),
              _ipaRow('북부', u.ipaN, !_south),
              if (u.dialect.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('남북 차이: ${u.dialect}', style: const TextStyle(fontSize: 13, color: AppTheme.accentInk, fontWeight: FontWeight.w700))),
            ]),
            if (consonant) ...[
              const SizedBox(height: 12),
              _box('📍 조음 위치', [Text(_placeKo[u.place]!, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.ink))]),
            ],
            if (consonant || vowel) ...[
              InkWell(
                onTap: () => setState(() => _showPic = !_showPic),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(children: [
                    Icon(_showPic ? Icons.expand_less : Icons.expand_more, size: 18, color: AppTheme.accent),
                    Text(vowel ? '모음 위치 그림 보기' : '자음 조음 위치 그림 보기', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.accent)),
                  ]),
                ),
              ),
              if (_showPic)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    color: Colors.white,
                    padding: const EdgeInsets.all(8),
                    child: Image.asset(vowel ? 'assets/images/ipa/ipa_vowel_chart.png' : 'assets/images/ipa/places_of_articulation.png', package: assetPackage, fit: BoxFit.contain),
                  ),
                ),
            ],
            const SizedBox(height: 12),
            _box('🇰🇷 한국어와 비교', [
              Text('비슷한 소리: ${u.koSim}', style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppTheme.ink)),
              const SizedBox(height: 6),
              Text(u.koDiff, style: const TextStyle(fontSize: 14, height: 1.55, color: AppTheme.ink2)),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _ipaRow(String label, String ipa, bool on) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          SizedBox(width: 44, child: Text(label, style: TextStyle(fontSize: 13, color: on ? AppTheme.ink : AppTheme.muted, fontWeight: on ? FontWeight.w800 : FontWeight.w500))),
          Text('[$ipa]', style: TextStyle(fontFamily: AppTheme.mono, fontSize: 17, color: on ? AppTheme.ink : AppTheme.muted, fontWeight: FontWeight.w600)),
        ]),
      );

  Widget _box(String title, List<Widget> children) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(AppTheme.rMd), border: Border.all(color: AppTheme.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppTheme.muted)),
          const SizedBox(height: 6),
          ...children,
        ]),
      );
}
