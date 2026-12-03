import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme.dart';

/// 이용약관·개인정보처리방침 주소(출시 점검 2026-11-09, uk 공통). 결제 화면에서 쓴다.
class Legal {
  Legal._();
  static const terms = 'https://talkverse.uk/terms/';
  static const privacy = 'https://talkverse.uk/talkverse/el/privacy/';
  static Future<void> open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
}

/// 「이용약관 · 개인정보처리방침」 한 줄 링크.
class LegalLinks extends StatelessWidget {
  const LegalLinks({super.key});
  @override
  Widget build(BuildContext context) {
    const link = TextStyle(fontSize: 12, color: AppTheme.accent, fontWeight: FontWeight.w700, decoration: TextDecoration.underline);
    return Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
      TextButton(onPressed: () => Legal.open(Legal.terms), child: const Text('이용약관', style: link)),
      const Text('·', style: TextStyle(color: AppTheme.muted)),
      TextButton(onPressed: () => Legal.open(Legal.privacy), child: const Text('개인정보처리방침', style: link)),
    ]);
  }
}
