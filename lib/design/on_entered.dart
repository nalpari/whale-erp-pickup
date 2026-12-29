import 'package:flutter/widgets.dart';

/// 화면이 다 들어온 뒤에 한 번 할 일. 가이드 목록에서 시트를 바로 열 때 쓴다.
mixin OnEntered<T extends StatefulWidget> on State<T> {
  Animation<double>? _entering;

  /// 없으면 아무것도 하지 않는다.
  VoidCallback? get onEntered;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (onEntered == null || _entering != null) return;
    _entering = ModalRoute.of(context)!.animation!..addStatusListener(_check);
    _check(_entering!.status);
  }

  void _check(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _entering!.removeStatusListener(_check);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) onEntered!();
    });
  }

  @override
  void dispose() {
    _entering?.removeStatusListener(_check);
    super.dispose();
  }
}
