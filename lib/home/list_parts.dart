import 'dart:async';

import 'package:flutter/material.dart';

import '../favorites/favorite_state.dart';
import '../navigation/app_nav.dart';
import '../navigation/screens.dart';
import '../widgets/app_theme.dart';
import '../widgets/photo.dart';
import '../widgets/product_tiles.dart';
import 'home_models.dart';

/// 홈 · 검색 · 즐겨찾기의 점포 목록이 함께 쓰는 조각. 모양은 `lib/widgets/store_list.dart` 에 있다.

/// [text] 에서 [query] 와 같은 글자(대소문자 무시)를 파란색으로(F-STRSCH).
TextSpan highlight(String text, String query, TextStyle style) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return TextSpan(text: text, style: style);
  final lower = text.toLowerCase();
  final hit = style.copyWith(color: AppColors.primary);
  final parts = <TextSpan>[];
  var at = 0;
  for (var i = lower.indexOf(q); i >= 0; i = lower.indexOf(q, at)) {
    if (i > at) parts.add(TextSpan(text: text.substring(at, i)));
    parts.add(TextSpan(text: text.substring(i, i + q.length), style: hit));
    at = i + q.length;
  }
  if (at < text.length) parts.add(TextSpan(text: text.substring(at)));
  return TextSpan(style: style, children: parts);
}

/// 거리와 도보 시간, 위치를 모르면 동 단위 주소(F-STRLST · FAV-15).
String? whereText(double? meters, StoreCard card) => meters != null
    ? distanceText(meters)
    : card.address == null
    ? null
    : dongAddress(card.address!);

/// 점포 사진. 준비중이고 사진이 없으면 글자 「준비중」만 보인다(F-STRLST).
Widget storePhoto(StoreSummary store, StoreCard card) =>
    !store.isOpen && card.imageUrl == null
    ? const SizedBox()
    : AppPhoto(card.imageUrl);

void openStore(StoreSummary store) => appNav.push<void>(
  AppScreen.storeMain,
  args: (storeId: store.id, productId: null),
);

/// 점포 카드 하나. 찜 수는 찜을 넣고 빼면 바로 바뀐다.
class StoreCardTile extends StatelessWidget {
  const StoreCardTile(
    this.store,
    this.meters,
    this.card, {
    super.key,
    this.markedName,
    this.markedMenus,
    this.onUnfavorite,
    this.menuCount = 3,
  });

  final StoreSummary store;
  final double? meters;
  final StoreCard card;

  /// 검색어를 강조한 점포명 · 메뉴(검색하기).
  final InlineSpan? markedName;
  final InlineSpan? markedMenus;

  /// 있으면 사진 아래에 [★ 찜 삭제]를 보인다(즐겨찾기).
  final VoidCallback? onUnfavorite;

  /// 메뉴 이름 수. 홈은 3개(F-STRLST), 즐겨찾기는 2개(S-FVLIST)다.
  final int menuCount;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: favorites,
    builder: (_, _) => StoreTile(
      photo: storePhoto(store, card),
      name: store.name,
      menus: card.menuNames.take(menuCount).join(', '),
      markedName: markedName,
      markedMenus: markedMenus,
      favorites: favorites.count(store.id, store.favorites),
      orders: store.orders,
      distance: whereText(meters, card),
      closed: !store.isOpen,
      onTap: () => openStore(store),
      onUnfavorite: onUnfavorite,
    ),
  );
}

/// 흰 바탕의 점포 카드 줄과 그 아래 [footer]. 카드는 화면 가까이의 것만 만든다.
List<Widget> storeCardSlivers(List<Widget> rows, {Widget? footer}) => [
  DecoratedSliver(
    decoration: const BoxDecoration(color: Colors.white),
    sliver: SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.edge),
      sliver: SliverList.list(children: rows),
    ),
  ),
  if (footer != null)
    SliverToBoxAdapter(
      child: ColoredBox(
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.edge,
            0,
            AppSpace.edge,
            16,
          ),
          child: footer,
        ),
      ),
    ),
];

/// 줄을 삭제하면 다음 줄이 그 자리로 올라온다. 빠르게 두 번 눌러 다음 줄까지 삭제하지 않도록
/// 삭제한 뒤 [time] 동안은 다음 삭제를 받지 않는다.
class DeleteHold {
  static const time = Duration(milliseconds: 600);

  Timer? _timer;

  /// 받으면 true 다.
  bool take() {
    if (_timer?.isActive ?? false) return false;
    _timer = Timer(time, () {});
    return true;
  }

  void dispose() => _timer?.cancel();
}

/// 목록을 세로로 끌 때만 키보드를 내린다. 검색칸의 긴 글이나 가로 카드를 옆으로 끌 때는 그대로다.
/// (`ScrollViewKeyboardDismissBehavior.onDrag` 는 안쪽 가로 스크롤에도 내린다.)
void hideKeyboardOnDrag(ScrollNotification n) {
  if (n is ScrollUpdateNotification &&
      n.dragDetails != null &&
      n.depth == 0 &&
      n.metrics.axis == Axis.vertical) {
    FocusManager.instance.primaryFocus?.unfocus();
  }
}
