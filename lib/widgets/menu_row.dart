import 'package:flutter/material.dart';

import 'app_icon.dart';
import 'app_theme.dart';
import 'keep_words.dart';
import 'motion.dart';

/// 메뉴 목록의 한 줄(Figma 45:2707). 화면 전체 너비가 눌리고, 누르는 동안 아래 선은 움직이지 않는다.
/// [onTap] 이 있으면 오른쪽에 화살표를, [value] 가 있으면 그 자리에 값을 보인다.
class MenuRow extends StatelessWidget {
  const MenuRow(this.name, {super.key, this.top = 24, this.value, this.onTap})
    : _last = false;

  /// 화살표와 아래 선이 없는 굵은 마지막 줄(로그아웃).
  const MenuRow.last(this.name, {super.key, required this.onTap})
    : top = 18,
      value = null,
      _last = true;

  final String name;

  /// 이름 위 여백.
  final double top;
  final String? value;
  final VoidCallback? onTap;
  final bool _last;

  static final _style = AppText.item.copyWith(
    fontSize: 16,
    letterSpacing: -0.4,
  );

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      // 아래 선(1)까지 더해 시안의 높이가 된다. 마지막 줄은 글자 자리만 시안과 같고 누르는 칸은 60 이다.
      padding: EdgeInsets.fromLTRB(26, top, 22, _last ? 18 : 23),
      child: Row(
        children: [
          Expanded(
            child: KeepWordsText(
              name,
              style: _style.copyWith(
                fontWeight: _last ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          if (value case final value?)
            Padding(
              padding: const EdgeInsets.only(left: 12, right: 4),
              child: Text(value, style: _style),
            )
          else if (!_last)
            const AppIcon('arrow', size: 24, color: AppColors.ink),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (onTap case final onTap?)
          Tappable(onTap: onTap, child: row)
        else
          MergeSemantics(child: row),
        if (!_last)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 22),
            child: ColoredBox(
              color: AppColors.tabLine,
              child: SizedBox(height: 1),
            ),
          ),
      ],
    );
  }
}
