import 'package:flutter/material.dart';

import '../navigation/app_nav.dart';
import 'app_theme.dart';

/// 바텀시트 틀: 제목과 [닫기](NAV-01), 기기 뒤로가기는 시트만 닫는다(NAV-12).
class SheetFrame extends StatelessWidget {
  const SheetFrame({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => BackScope(
    child: SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.side, 20, 8, 8),
            child: Row(
              children: [
                Expanded(child: Text(title, style: AppText.section)),
                IconButton(
                  onPressed: appNav.back,
                  tooltip: '닫기',
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Flexible(child: child),
        ],
      ),
    ),
  );
}
