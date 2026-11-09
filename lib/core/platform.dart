import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/widgets.dart';

/// 넓은 화면(아이패드·갤탭·폴드 펼침, 가로 720 이상) 판정 — 한 곳에서만.
bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= 720;

/// 화면 아래 시스템 영역(아이폰 홈 인디케이터, 갤럭시 제스처 바) 높이.
double bottomInset(BuildContext context) => MediaQuery.paddingOf(context).bottom;

/// iOS 인가(결제 화면의 구독 해지 안내 등).
bool get isIOS => defaultTargetPlatform == TargetPlatform.iOS;
