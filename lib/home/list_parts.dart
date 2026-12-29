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
  });

  final StoreSummary store;
  final double? meters;
  final StoreCard card;

  /// 검색어를 강조한 점포명 · 메뉴(검색하기).
  final InlineSpan? markedName;
  final InlineSpan? markedMenus;

  /// 있으면 사진 아래에 [★ 찜 삭제]를 보인다(즐겨찾기).
  final VoidCallback? onUnfavorite;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: favorites,
    builder: (_, _) => StoreTile(
      photo: storePhoto(store, card),
      name: store.name,
      menus: card.menuNames.take(3).join(', '),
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
