import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../navigation/app_nav.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_theme.dart';
import '../widgets/keep_words.dart';
import '../widgets/layer_sheet.dart';

/// 점포 지도 시트(Figma 75:2306)를 띄운다.
Future<void> showStoreMap(String store) =>
    appNav.layerSheet<void>(_MapSheet(store));

class _MapSheet extends StatelessWidget {
  const _MapSheet(this.store);

  final String store;

  @override
  Widget build(BuildContext context) => SheetBase(
    side: 12,
    bottom: 12,
    children: [
      const SizedBox(height: 12),
      Flexible(
        child: SizedBox(
          height: 710,
          child: Semantics(
            label: '$store 위치 지도',
            image: true,
            excludeSemantics: true,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LayoutBuilder(builder: (_, box) => _map(box.biggest)),
            ),
          ),
        ),
      ),
    ],
  );

  /// 지도는 그림이다. 실제 앱에서는 이 자리에 카카오맵을 넣는다.
  Widget _map(Size size) {
    // 시안의 너비 351 에서 점포는 왼쪽에서 204.5, 세로 가운데에서 77 위에 있다.
    // 그림이 너비에 맞춰 커지므로 자리도 너비에 맞춘다.
    final x = size.width * 204.5 / 351;
    final y = size.height / 2 - size.width * 77 / 351;
    // 이름이 길어도 지도 밖으로 나가지 않는 너비.
    final half = math.min(x, size.width - x) - 8;
    return Stack(
      children: [
        Positioned.fill(
          child: Image.asset('assets/design/map_sheet.jpg', fit: BoxFit.cover),
        ),
        Positioned(
          left: x - half,
          width: half * 2,
          bottom: size.height - y - 14,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [_name(), const AppIcon('map_pin', size: 28)],
          ),
        ),
      ],
    );
  }

  Widget _name() => ClipRRect(
    borderRadius: BorderRadius.circular(100),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 1, sigmaY: 1),
      child: Container(
        constraints: const BoxConstraints(minHeight: 38),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        color: AppColors.pay.withValues(alpha: 0.8),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: KeepWordsText(
            store,
            textAlign: TextAlign.center,
            style: AppText.itemSub.copyWith(
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
        ),
      ),
    ),
  );
}
