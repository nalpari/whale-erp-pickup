import 'package:flutter/material.dart';

import 'app_icon.dart';
import 'app_theme.dart';
import 'badges.dart';
import 'count_stepper.dart';
import 'format.dart';
import 'keep_words.dart';
import 'motion.dart';
import 'order_steps.dart';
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

  /// 예: 「아메리카노 외 2개, 9,300원」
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
    this.distance,
    this.markedName,
    this.markedMenus,
    this.closed = false,
    this.onTap,
    this.onUnfavorite,
  });

  final Widget photo;
  final String name;
  final String menus;

  /// 검색어만 색을 바꾼 이름과 메뉴. 있으면 [name] · [menus] 대신 보인다.
  final InlineSpan? markedName;
  final InlineSpan? markedMenus;
  final int favorites;
  final int orders;

  /// 예: 「58m 도보 1분」. 기준 위치가 없으면 동 단위 주소, 주소도 모르면 null 이라 줄을 숨긴다.
  final String? distance;

  /// 준비중이면 사진 위에 「준비중」을 겹친다.
  final bool closed;
  final VoidCallback? onTap;

  /// 있으면 사진 아래에 [★ 찜 삭제]를 보인다. 누르는 칸 때문에 카드가 시안보다 15 길다.
  final VoidCallback? onUnfavorite;

  @override
  Widget build(BuildContext context) => _PhotoRow(
    photo: photo,
    gap: 28,
    closed: closed,
    onTap: onTap,
    under: onUnfavorite == null
        ? null
        : _Unfavorite(store: name, onTap: onUnfavorite!),
    children: [
      KeepWordsText.rich(
        markedName ?? TextSpan(text: name),
        style: AppText.itemName,
      ),
      // 메뉴가 없는 점포는 줄을 숨긴다.
      if (markedMenus != null || menus.isNotEmpty) ...[
        const SizedBox(height: 5),
        KeepWordsText.rich(
          markedMenus ?? TextSpan(text: menus),
          style: AppText.itemSub,
        ),
      ],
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
      if (distance case final distance?) ...[
        const SizedBox(height: 1),
        _IconText('map', distance),
      ],
    ],
  );
}

/// 찜 목록의 [★ 찜 삭제]. 글은 사진 아래 8 에 보이고 누르는 칸은 44 다.
class _Unfavorite extends StatelessWidget {
  const _Unfavorite({required this.store, required this.onTap});

  final String store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    label: '$store 찜 삭제',
    child: ConstrainedBox(
      constraints: const BoxConstraints.tightFor(width: _Photo.size)
          .copyWith(minHeight: 44),
      child: Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 15),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            spacing: 6,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.page,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(
                  dimension: 20,
                  child: Center(child: AppIcon('star', size: 10)),
                ),
              ),
              Text(
                '찜 삭제',
                style: AppText.itemSub.copyWith(color: AppColors.primary),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// 검색 결과 점포 카드(Figma 「Store_search」). 옆으로 나란히 놓는다.
class SearchTile extends StatelessWidget {
  const SearchTile({
    super.key,
    required this.photo,
    required this.name,
    required this.address,
    this.width = 110,
    this.closed = false,
    this.onTap,
  });

  final Widget photo;

  /// 검색어만 색을 바꾼 이름.
  final InlineSpan name;

  /// 모르면 그 줄을 보이지 않는다.
  final String? address;

  /// 글자를 크게 쓰면 넓힌다.
  final double width;

  /// 준비중이면 사진 위에 「준비중」을 겹친다.
  final bool closed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => _tappable(
    onTap,
    SizedBox(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Photo(photo, cover: closed ? '준비중' : null),
          const SizedBox(height: 10),
          Column(
            children: [
              KeepWordsText.rich(
                name,
                style: AppText.itemName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (address case final a?) ...[
                const SizedBox(height: 1),
                KeepWordsText(
                  a,
                  textAlign: TextAlign.center,
                  style: AppText.itemSub,
                ),
              ],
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
    this.badges = const [],
    this.soldOut = false,
    this.onTap,
  });

  final Widget photo;
  final String name;

  /// 두 줄까지 보인다. 비어 있으면 줄이 없다.
  final String description;
  final int price;

  /// 할인 전 금액. 있으면 취소선으로 보인다.
  final int? originalPrice;

  /// 상품 뱃지. 이름 위에 보인다.
  final List<MenuBadge> badges;

  /// 일시품절이면 흐리게 덮고 눌리지 않는다. 덮개는 카드보다 위 8 · 아래 7 크다.
  final bool soldOut;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => soldOut
      ? Tappable(
          onTap: null,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              _row(null),
              Positioned(
                left: 0,
                right: 0,
                top: -8,
                bottom: -7,
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.veil,
                    border: Border.all(color: AppColors.sheetLine),
                    borderRadius: BorderRadius.circular(32),
                  ),
                  child: const Text(
                    '일시품절',
                    style: TextStyle(
                      fontFamily: AppText.family,
                      fontSize: 17,
                      height: 1.5,
                      leadingDistribution: TextLeadingDistribution.even,
                      letterSpacing: -0.425,
                      fontWeight: FontWeight.w500,
                      color: AppColors.alert,
                    ),
                  ),
                ),
              ),
            ],
          ),
        )
      : _row(onTap);

  Widget _row(VoidCallback? onTap) => _PhotoRow(
    photo: photo,
    gap: 28,
    onTap: onTap,
    children: [
      if (badges.isNotEmpty) ...[
        const SizedBox(height: 6),
        Badges(badges, tall: true),
        const SizedBox(height: 6),
      ],
      KeepWordsText(name, style: AppText.itemName),
      if (description.isNotEmpty) ...[
        const SizedBox(height: 1),
        KeepWordsText(
          description,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppText.itemSub,
        ),
      ],
      const SizedBox(height: 4),
      PriceLine(
        price,
        originalPrice,
        color: AppColors.ink,
        strike: AppColors.sub,
      ),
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
    this.onChangeOption,
    required this.onDelete,
    this.onAddMenu,
    this.line = true,
    this.alert,
  });

  final String name;
  final int price;
  final int? originalPrice;

  /// 옵션 이름과 화면에 보일 금액 글자.
  final List<(String, String)> options;

  /// 총가격. 셈할 수 없는 줄(필수옵션 미선택 등)이면 null 이고 「-」로 보인다.
  final int? total;

  /// 이름 아래 빨간 글(「필수옵션 미선택」 등).
  final String? alert;
  final int count;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  /// 없으면 [옵션변경]을 숨긴다.
  final VoidCallback? onChangeOption;
  final VoidCallback onDelete;

  /// 없으면 [메뉴추가]를 숨긴다.
  final VoidCallback? onAddMenu;

  /// 아래 여백과 선. 목록의 마지막 줄이면 없앤다.
  final bool line;

  @override
  Widget build(BuildContext context) {
    final option = AppText.itemSub.copyWith(color: AppColors.ink);
    final totalStyle = AppText.nameLarge;
    return AnimatedContainer(
      duration: AppMotion.move(context, AppMotion.reveal),
      curve: AppMotion.curve,
      padding: EdgeInsets.only(top: 18, bottom: line ? 31 : 0),
      decoration: BoxDecoration(
        border: Border(
          bottom: line
              ? const BorderSide(color: AppColors.soft)
              : BorderSide.none,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 이름이 길거나 글자가 크면 버튼은 다음 줄로 내려간다.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  KeepWordsText(name, style: AppText.itemName),
                  if (alert case final alert?)
                    KeepWordsText(
                      alert,
                      style: AppText.itemSub.copyWith(color: AppColors.alert),
                    ),
                  PriceLine(
                    price,
                    originalPrice,
                    color: AppColors.ink,
                    strike: AppColors.strike,
                  ),
                ],
              ),
              Wrap(
                spacing: 4,
                children: [
                  if (onChangeOption != null)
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
          SizedBox(height: options.isEmpty ? 8 : 16),
          _pair(
            '총가격',
            total == null ? '-' : won(total!),
            totalStyle,
            totalStyle,
          ),
          const SizedBox(height: 19),
          CountStepper.filled(count: count, onMinus: onMinus, onPlus: onPlus),
          if (onAddMenu != null) ...[
            const SizedBox(height: 16),
            AddMenuButton(onTap: onAddMenu),
          ],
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

/// 담은 메뉴 아래의 [메뉴추가].
class AddMenuButton extends StatelessWidget {
  const AddMenuButton({super.key, required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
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
  );
}

/// 주문내역의 주문 하나(Figma 25:2107). 화면 너비를 다 쓰는 흰 묶음이다.
class HistoryTile extends StatelessWidget {
  const HistoryTile({
    super.key,
    required this.photo,
    required this.date,
    required this.summary,
    required this.store,
    required this.step,
    this.canceled = false,
    this.onTap,
  });

  final Widget photo;

  /// 「26.11.04 09:18」.
  final String date;

  /// 「코튼크림말차라떼 3개」 · 「코튼크림말차라떼 외 2개」. 길면 줄이 바뀐다.
  final String summary;
  final String store;

  /// [OrderSteps.names] 가운데 지금 단계의 자리. 끝나지 않았으면 그 상태의 뱃지가 보인다.
  final int step;

  /// 사진 위에 「주문취소」를 겹치고 단계를 모두 회색으로 보인다.
  final bool canceled;
  final VoidCallback? onTap;

  static const _line = BorderSide(color: AppColors.tabLine);

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: _line, bottom: _line),
    ),
    child: _tappable(
      onTap,
      Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.edge,
              25,
              AppSpace.edge,
              17,
            ),
            decoration: const BoxDecoration(border: Border(bottom: _line)),
            child: OrderSteps(current: step, canceled: canceled),
          ),
          Padding(
            // 뱃지가 있으면 글이 사진보다 4 넘게 내려온다. 사진 아래에 4 를 더해 맞춘다.
            padding: const EdgeInsets.fromLTRB(
              AppSpace.edge,
              24,
              AppSpace.edge,
              19,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 28,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: _Photo(photo, cover: canceled ? '주문취소' : null),
                ),
                Expanded(child: _texts()),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _texts() {
    final badge = !canceled && step < orderBadges.length
        ? orderBadges[step]
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: badge == null ? 3 : 8),
        if (badge != null) ...[
          Badges([badge], tall: true),
          const SizedBox(height: 7),
        ],
        Text(date, style: AppText.itemSub),
        KeepWordsText(summary, style: AppText.itemName),
        const SizedBox(height: 6),
        PlaceName(store, style: AppText.item.copyWith(color: AppColors.sub)),
      ],
    );
  }
}

Widget _tappable(VoidCallback? onTap, Widget child) =>
    onTap == null ? child : Tappable(onTap: onTap, child: child);

/// 왼쪽 사진, 오른쪽 글자.
class _PhotoRow extends StatelessWidget {
  const _PhotoRow({
    required this.photo,
    required this.gap,
    this.closed = false,
    this.under,
    required this.onTap,
    required this.children,
  });

  final Widget photo;
  final double gap;
  final bool closed;

  /// 사진 아래.
  final Widget? under;
  final VoidCallback? onTap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => _tappable(
    onTap,
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            _Photo(photo, cover: closed ? '준비중' : null),
            ?under,
          ],
        ),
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
  const _Photo(this.child, {this.cover});

  static const size = 84.0;

  final Widget child;

  /// 있으면 사진을 어둡게 하고 이 글을 겹친다.
  final String? cover;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(28),
    child: SizedBox.square(
      dimension: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            child: ColoredBox(color: AppColors.page, child: child),
          ),
          if (cover case final cover?)
            ColoredBox(
              color: AppColors.closed,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    cover,
                    // 시안은 500 이다. 얇아 보여 한 단계 굵게 했다(2026-12-28 오너 지적).
                    style: AppText.itemSub.copyWith(
                      fontWeight: FontWeight.w600,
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

/// 지도 아이콘과 점포명. 줄이 바뀌면 아이콘은 첫 줄에 있다.
class PlaceName extends StatelessWidget {
  const PlaceName(this.name, {super.key, required this.style});

  final String name;

  /// 아이콘도 이 글자색이다.
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 4,
    children: [
      // 아이콘 칸(15)이 시안의 그림(12)보다 넓어 양옆으로 넘겨 그린다.
      SizedBox(
        width: 12,
        height:
            MediaQuery.textScalerOf(context).scale(style.fontSize!) *
            style.height!,
        child: OverflowBox(
          maxWidth: 15,
          child: AppIcon('map', size: 15, color: style.color),
        ),
      ),
      Expanded(child: KeepWordsText(name, style: style)),
    ],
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

/// 금액과 취소선 그은 할인 전 금액.
class PriceLine extends StatelessWidget {
  const PriceLine(
    this.price,
    this.original, {
    super.key,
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
    crossAxisAlignment: WrapCrossAlignment.end,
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
