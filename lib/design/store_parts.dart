import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../navigation/app_nav.dart';
import '../widgets/app_theme.dart';
import '../widgets/bottom_nav.dart';

export '../widgets/store_list.dart';

// 홈 · 주소검색 · 검색하기 · 즐겨찾기 시안이 함께 쓰는 조각. 실제 화면도 쓰는 것은 `lib/widgets/store_list.dart` 에 있다.

/// 아직 갈 화면이 없어 누르는 느낌만 준다.
void noop() {}

/// 입력한 값이 있을 때 나가도 되는지 묻는다(NAV-13). 실제 화면과 같은 팝업이다.
Future<bool> askLeave() => appNav.confirmLeave();

/// 위의 머리줄과 아래 메뉴는 고정하고 가운데만 스크롤한다. 묶음 사이에는 회색이 10 보인다.
/// 키보드가 뜨면 하단 메뉴를 숨기고 스크롤 칸이 키보드 위에서 끝난다.
class SampleFrame extends StatelessWidget {
  const SampleFrame({
    super.key,
    required this.header,
    this.line = true,
    this.sections = const [],
    this.body,
    this.controller,
    this.nav,
  });

  final Widget header;

  /// 머리줄 아래 옅은 선.
  final bool line;
  final List<Widget> sections;

  /// 가운데를 직접 만들 때 [sections] 대신 넣는다.
  final Widget? body;
  final ScrollController? controller;
  final Widget? nav;

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Material(
        color: Colors.white,
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: line
                    ? const Border(bottom: BorderSide(color: AppColors.page))
                    : null,
              ),
              child: SafeArea(bottom: false, child: header),
            ),
            Expanded(
              child:
                  body ??
                  SingleChildScrollView(
                    controller: controller,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: SampleSections(sections, safeBottom: nav == null),
                  ),
            ),
            if (keyboard > 0) SizedBox(height: keyboard) else ?nav,
          ],
        ),
      ),
    );
  }
}

/// 위에서 아래로 놓은 묶음. 사이에 회색이 10 보인다.
class SampleSections extends StatelessWidget {
  const SampleSections(this.sections, {super.key, this.safeBottom = true});

  final List<Widget> sections;

  /// 끝에 기기의 아래 안전 영역만큼 자리를 더한다.
  final bool safeBottom;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, section) in sections.indexed) ...[
        if (i > 0)
          const ColoredBox(color: AppColors.page, child: SizedBox(height: 10)),
        section,
      ],
      if (safeBottom) SizedBox(height: MediaQuery.paddingOf(context).bottom),
    ],
  );
}

/// 하단 메뉴 네 칸. [onTab] 이 없으면 눌러도 이동하지 않는다.
class SampleNav extends StatelessWidget {
  const SampleNav({super.key, required this.index, this.onTab});

  final int index;
  final ValueChanged<int>? onTab;

  @override
  Widget build(BuildContext context) => BottomNav(
    items: const [
      (icon: 'nav_home', label: '홈'),
      (icon: 'nav_favorite', label: '찜'),
      (icon: 'nav_orders', label: '주문내역'),
      (icon: 'nav_my', label: '마이페이지'),
    ],
    index: index,
    onChanged: onTab ?? (_) {},
  );
}
