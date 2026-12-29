import 'package:flutter/material.dart';

import 'app_theme.dart';

/// 서버 사진. 주소가 없거나 읽지 못하면 기본 그림이다(서명 주소는 300초).
class AppPhoto extends StatelessWidget {
  const AppPhoto(
    this.url, {
    super.key,
    this.fit = BoxFit.cover,
    this.dark = false,
  });

  final String? url;
  final BoxFit fit;

  /// 검은 바탕 위(사진 전체 화면)에서 쓰는 기본 그림.
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final empty = ColoredBox(
      color: dark ? Colors.black : AppColors.page,
      child: const Center(
        child: Icon(
          Icons.local_cafe_outlined,
          color: AppColors.tabOff,
          size: 32,
        ),
      ),
    );
    final u = url;
    if (u == null) return empty;
    return Image.network(
      u,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, e, _) {
        // 서명된 사진 주소가 오류 문구에 들어 있어 오류 유형만 기록한다.
        debugPrint('AppPhoto: ${e.runtimeType}');
        return empty;
      },
    );
  }
}
