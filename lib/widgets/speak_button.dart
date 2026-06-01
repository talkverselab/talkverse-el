import 'package:flutter/material.dart';

import '../core/speech_service.dart';
import '../core/theme.dart';

/// 작은 발음 듣기 버튼 — 베트남어 문장을 탭하면 재생(vbee mp3→기기TTS 폴백).
class SpeakButton extends StatelessWidget {
  final String vi;
  final double size;
  const SpeakButton(this.vi, {super.key, this.size = 30});

  @override
  Widget build(BuildContext context) {
    return InkResponse(
      onTap: () => SpeechService.instance.speak(vi),
      radius: size * 0.72,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppTheme.violet.withValues(alpha: 0.12),
        ),
        child: Icon(Icons.volume_up_rounded,
            size: size * 0.6, color: AppTheme.violet),
      ),
    );
  }
}
