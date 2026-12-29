import 'package:flutter/material.dart';

import '../navigation/screen_frame.dart';
import '../navigation/screens.dart';
import '../widgets/app_theme.dart';
import '../widgets/motion.dart';

/// 묶음 여러 개를 한 화면에 모은 가이드의 틀. 위의 묶음 이름을 누르면 그 위치로 스크롤한다.
/// 디자인 가이드와 컴포넌트 화면이 함께 쓴다.
class GuidePage extends StatefulWidget {
  const GuidePage({super.key, required this.title, required this.sections});

  final String title;

  /// 묶음 이름과 내용. 이름은 서로 달라야 한다.
  final List<(String, Widget)> sections;

  @override
  State<GuidePage> createState() => _GuidePageState();
}

class _GuidePageState extends State<GuidePage> {
  final _keys = <String, GlobalKey>{};

  GlobalKey _key(String name) => _keys.putIfAbsent(name, GlobalKey.new);

  void _jump(String name) => Scrollable.ensureVisible(
    _key(name).currentContext!,
    duration: AppMotion.move(context, AppMotion.tab),
    curve: AppMotion.curve,
  );

  @override
  Widget build(BuildContext context) => ScreenFrame(
    screen: AppScreen.search,
    title: widget.title,
    background: Colors.white,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.tabLine)),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                for (final (name, _) in widget.sections)
                  Tappable(
                    onTap: () => _jump(name),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 48),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      child: Text(name, style: AppText.itemName),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          // 묶음 위치로 바로 옮길 수 있게 모두 미리 그린다(ListView 는 보이는 것만 그린다).
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(bottom: 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (name, body) in widget.sections)
                  KeyedSubtree(key: _key(name), child: body),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
