import 'package:flutter/material.dart';

import 'app_icon.dart';
import 'app_theme.dart';
import 'count_stepper.dart';
import 'format.dart';
import 'keep_words.dart';
import 'motion.dart';
import 'small_button.dart';

/// 다시 주문할 점포 카드(Figma 「Product_reorder」).
class ReorderTile extends StatelessWidget {
  const ReorderTile({
    super.key,
    required this.photo,
    required this.name,
    required this.summary,
    required this.onReorder,
    this.closed = false,
    this.onTap,
  });

  final Widget photo;
  final String name;

  /// 예: 「아메리카노 외 2건, 9,300원」
  final String summary;
  final VoidCallback onReorder;

  /// 준비중이면 [재주문] 자리에 눌리지 않는 「준비중」을 보인다.
  final bool closed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => _PhotoRow(
    photo: photo,
    gap: 18,
    onTap: onTap,
    children: [
      KeepWordsText(name, style: AppText.itemName),
      const SizedBox(height: 1),
      KeepWordsText(summary, style: AppText.itemSub),
      // 누르는 칸(44) 안에서 버튼(30)은 가운데에 보인다.
      SmallButton(
        closed ? '준비중' : '재주문',
        onTap: closed ? null : onReorder,
        radius: 8,
        weight: FontWeight.w600,
        color: closed ? AppColors.hint : AppColors.primary,
        border: closed ? AppColors.soft : AppColors.primary,
      ),
    ],
  );
}

/// 점포 카드(Figma 「Store」).
class StoreTile extends StatelessWidget {
  const StoreTile({
    super.key,
    required this.photo,
    required this.name,
    required this.menus,
    required this.favorites,
    required this.orders,
    required this.distance,
    this.closed = false,
    this.onTap,
  });

  final Widget photo;
  final String name;
  final String menus;
  final int favorites;
  final int orders;

  /// 예: 「58m 도보 1분」. 기준 위치가 없으면 동 단위 주소.
  final String distance;

  /// 준비중이면 사진 위에 「준비중」을 겹친다.
  final bool closed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => _PhotoRow(
    photo: photo,
    gap: 28,
    closed: closed,
    onTap: onTap,
    children: [
      KeepWordsText(name, style: AppText.itemName),
      const SizedBox(height: 5),
      KeepWordsText(menus, style: AppText.itemSub),
      // 시안의 줄은 앞줄의 줄 높이와 1 겹친다.
      Transform.translate(
        offset: const Offset(0, -1),
        child: Wrap(
          spacing: 9,
          children: [
            _IconText('fav', '$favorites', semantics: '찜 $favorites'),
            Text('주문수 : $orders', style: AppText.itemSub),
          ],
        ),
      ),
      const SizedBox(height: 1),
      _IconText('map', distance),
    ],
  );
}

/// 검색 결과 점포 카드(Figma 「Store_search」). 옆으로 나란히 놓는다.
class SearchTile extends StatelessWidget {
  const SearchTile({
    super.key,
    required this.photo,
    required this.name,
    required this.address,
    this.onTap,
  });

  final Widget photo;

  /// 검색어만 색을 바꾼 이름.
  final InlineSpan name;
  final String address;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => _tappable(
    onTap,
    SizedBox(
      width: 110,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Photo(photo),
          const SizedBox(height: 10),
          Column(
            children: [
              KeepWordsText.rich(
                name,
                style: AppText.itemName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 1),
              KeepWordsText(
                address,
                textAlign: TextAlign.center,
                style: AppText.itemSub,
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// 메뉴와 금액 카드(Figma 「Store_price」).
class PriceTile extends StatelessWidget {
  const PriceTile({
    super.key,
    required this.photo,
    required this.name,
    required this.description,
    required this.price,
    this.originalPrice,
    this.onTap,
  });

  final Widget photo;
  final String name;
  final String description;
  final int price;

  /// 할인 전 금액. 있으면 취소선으로 보인다.
  final int? originalPrice;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => _PhotoRow(
    photo: photo,
    gap: 28,
    onTap: onTap,
    children: [
      KeepWordsText(name, style: AppText.itemName),
      const SizedBox(height: 1),
      KeepWordsText(description, style: AppText.itemSub),
      const SizedBox(height: 4),
      _Price(price, originalPrice, color: AppColors.ink, strike: AppColors.sub),
    ],
  );
}

/// 장바구니에 넣은 메뉴 한 건(Figma 「Order Product」).
/// 금액은 계산하지 않고 받은 값을 그대로 보인다.
class OrderTile extends StatelessWidget {
  const OrderTile({
    super.key,
    required this.name,
    required this.price,
    this.originalPrice,
    required this.options,
    required this.total,
    required this.count,
    required this.onMinus,
    required this.onPlus,
    required this.onChangeOption,
    required this.onDelete,
    required this.onAddMenu,
  });

  final String name;
  final int price;
  final int? originalPrice;

  /// 옵션 이름과 화면에 보일 금액 글자.
  final List<(String, String)> options;
  final int total;
  final int count;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final VoidCallback onChangeOption;
  final VoidCallback onDelete;
  final VoidCallback onAddMenu;

  @override
  Widget build(BuildContext context) {
    final option = AppText.itemSub.copyWith(color: AppColors.ink);
    final totalStyle = AppText.itemName.copyWith(
      fontSize: 18,
      letterSpacing: -0.45,
      fontWeight: FontWeight.w700,
    );
    return Container(
      padding: const EdgeInsets.only(top: 18, bottom: 31),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.soft)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 이름이 길거나 글자가 크면 버튼은 다음 줄로 내려간다.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  KeepWordsText(
                    name,
                    style: AppText.itemName.copyWith(color: AppColors.dark),
                  ),
                  _Price(
                    price,
                    originalPrice,
                    color: AppColors.dark,
                    strike: AppColors.strike,
                  ),
                ],
              ),
              Wrap(
                spacing: 4,
                children: [
                  SmallButton(
                    '옵션변경',
                    onTap: onChangeOption,
                    color: Colors.white,
                    back: AppColors.ink,
                    border: AppColors.ink,
                  ),
                  SmallButton(
                    '삭제',
                    onTap: onDelete,
                    color: AppColors.hint,
                    border: AppColors.soft,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          const ColoredBox(color: AppColors.soft, child: SizedBox(height: 1)),
          const SizedBox(height: 17),
          for (final (i, (label, price)) in options.indexed) ...[
            if (i > 0) const SizedBox(height: 8),
            _pair(
              label,
              price,
              option,
              option.copyWith(fontWeight: FontWeight.w500),
            ),
          ],
          const SizedBox(height: 16),
          _pair('총가격', won(total), totalStyle, totalStyle),
          const SizedBox(height: 18),
          CountStepper.filled(count: count, onMinus: onMinus, onPlus: onPlus),
          const SizedBox(height: 17),
          Tappable(
            onTap: onAddMenu,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: AppColors.soft),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const AppIcon('plus', size: 14, color: AppColors.ink),
                  const SizedBox(width: 10),
                  Flexible(child: Text('메뉴추가', style: AppText.itemName)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _pair(String a, String b, TextStyle left, TextStyle right) =>
      MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: KeepWordsText(a, style: left)),
            const SizedBox(width: 12),
            Text(b, style: right),
          ],
        ),
      );
}

Widget _tappable(VoidCallback? onTap, Widget child) =>
    onTap == null ? child : Tappable(onTap: onTap, child: child);

/// 왼쪽 사진, 오른쪽 글자.
class _PhotoRow extends StatelessWidget {
  const _PhotoRow({
    required this.photo,
    required this.gap,
    this.closed = false,
    required this.onTap,
    required this.children,
  });

  final Widget photo;
  final double gap;
  final bool closed;
  final VoidCallback? onTap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => _tappable(
    onTap,
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Photo(photo, closed: closed),
        SizedBox(width: gap),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ),
      ],
    ),
  );
}

class _Photo extends StatelessWidget {
  const _Photo(this.child, {this.closed = false});

  final Widget child;
  final bool closed;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(28),
    child: SizedBox.square(
      dimension: 84,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            child: ColoredBox(color: AppColors.page, child: child),
          ),
          if (closed)
            ColoredBox(
              color: AppColors.closed,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '준비중',
                    style: AppText.itemSub.copyWith(
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _IconText extends StatelessWidget {
  const _IconText(this.icon, this.text, {this.semantics});

  final String icon;
  final String text;
  final String? semantics;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      AppIcon(icon, size: 15, color: AppColors.mark),
      const SizedBox(width: 4),
      Flexible(
        child: KeepWordsText(
          text,
          semanticsLabel: semantics,
          style: AppText.itemSub,
        ),
      ),
    ],
  );
}

class _Price extends StatelessWidget {
  const _Price(
    this.price,
    this.original, {
    required this.color,
    required this.strike,
  });

  final int price;
  final int? original;
  final Color color;
  final Color strike;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(
        won(price),
        style: AppText.itemName.copyWith(
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
      if (original != null)
        Text(
          won(original!),
          semanticsLabel: '할인 전 ${won(original!)}',
          style: AppText.itemSub.copyWith(
            color: strike,
            decoration: TextDecoration.lineThrough,
            decorationColor: strike,
          ),
        ),
    ],
  );
}
