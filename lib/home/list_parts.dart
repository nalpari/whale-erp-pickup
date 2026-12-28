import 'package:flutter/material.dart';

import '../favorites/favorite_state.dart';
import '../navigation/app_nav.dart';
import '../navigation/screens.dart';
import '../widgets/app_theme.dart';
import '../widgets/photo.dart';
import '../widgets/sheet_frame.dart';
import 'home_models.dart';

/// 홈 · 검색 · 즐겨찾기의 점포 목록이 함께 쓰는 조각.

/// 누르는 칸(홈 검색창 · 위치 버튼).
class ListField extends StatelessWidget {
  const ListField({
    super.key,
    required this.child,
    required this.onTap,
    this.color,
    this.label,
  });

  final Widget child;
  final VoidCallback onTap;
  final Color? color;

  /// 화면 낭독기가 칸 내용 앞에 읽는 이름.
  final String? label;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      label: label,
      child: Material(
        color: color ?? Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpace.radius),
          side: color == null
              ? const BorderSide(color: AppColors.fieldLine)
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpace.radius),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: child,
          ),
        ),
      ),
    ),
  );
}

/// 검색어 입력칸. [onSubmit] 은 키보드 [검색] · 돋보기를 누를 때다.
class SearchInput extends StatelessWidget {
  const SearchInput({
    super.key,
    required this.controller,
    required this.hint,
    required this.onSubmit,
    this.autofocus = false,
    this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final VoidCallback onSubmit;
  final bool autofocus;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    autofocus: autofocus,
    textInputAction: TextInputAction.search,
    maxLength: 50,
    onSubmitted: (_) => onSubmit(),
    onChanged: onChanged,
    style: AppText.body,
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: AppText.small,
      counterText: '',
      filled: true,
      fillColor: AppColors.page,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpace.radius),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      suffixIcon: IconButton(
        onPressed: onSubmit,
        tooltip: '검색하기',
        icon: const Icon(Icons.search, color: AppColors.ink),
      ),
    ),
  );
}

class ListChip extends StatelessWidget {
  const ListChip({
    super.key,
    required this.child,
    required this.onTap,
    this.on = false,
  });

  final Widget child;
  final VoidCallback onTap;
  final bool on;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      minimumSize: const Size.fromHeight(48),
      backgroundColor: on ? AppColors.primary : Colors.white,
      foregroundColor: on ? Colors.white : AppColors.ink,
      side: on ? null : const BorderSide(color: AppColors.fieldLine),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      textStyle: const TextStyle(fontFamily: AppText.family, fontSize: 14),
    ),
    child: child,
  );
}

/// 정렬 · [영업중] · [초기화] 한 줄.
class FilterBar extends StatelessWidget {
  const FilterBar({
    super.key,
    required this.sortLabel,
    required this.onSort,
    required this.openOnly,
    required this.onOpen,
    required this.onReset,
  });

  final String sortLabel;
  final VoidCallback onSort;
  final bool openOnly;
  final VoidCallback onOpen;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          label: '정렬',
          child: ListChip(
            onTap: onSort,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    sortLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(Icons.expand_more, size: 18),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(width: 6),
      // 이름 「영업중」과 켜짐 · 꺼짐을 한 번에 읽는다.
      Expanded(
        child: MergeSemantics(
          child: Semantics(
            toggled: openOnly,
            child: ListChip(
              on: openOnly,
              onTap: onOpen,
              child: const Text('영업중'),
            ),
          ),
        ),
      ),
      const SizedBox(width: 6),
      Expanded(
        child: ListChip(
          onTap: onReset,
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.refresh, size: 18),
              SizedBox(width: 4),
              Text('초기화'),
            ],
          ),
        ),
      ),
    ],
  );
}

/// 정렬 바텀시트. 선택하면 그 값으로 닫힌다.
class SortSheet<T> extends StatelessWidget {
  const SortSheet({
    super.key,
    required this.values,
    required this.current,
    required this.label,
  });

  final List<T> values;
  final T current;
  final String Function(T) label;

  @override
  Widget build(BuildContext context) => SheetFrame(
    title: '정렬',
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final s in values)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpace.side,
            ),
            title: Text(
              label(s),
              style: s == current ? AppText.strong : AppText.body,
            ),
            trailing: s == current
                ? const Icon(Icons.check, color: AppColors.primary)
                : null,
            selected: s == current,
            onTap: () => appNav.close(s),
          ),
      ],
    ),
  );
}

/// 제목 옆 건수 — 99를 넘으면 「99+」.
class CountBadge extends StatelessWidget {
  const CountBadge(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.primary,
      borderRadius: BorderRadius.all(Radius.circular(12)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      child: Text(count > 99 ? '99+' : '$count', style: AppText.badge),
    ),
  );
}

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

/// 점포 한 줄: 사진 · 점포명 · [line] · ★ 찜 수 · 주문수 · 거리. 누르면 점포 메인.
class StoreRow extends StatelessWidget {
  const StoreRow(
    this.store,
    this.meters,
    this.card, {
    super.key,
    this.line,
    this.query = '',
    this.below,
  });

  final StoreSummary store;
  final double? meters;
  final StoreCard card;

  /// 둘째 줄. 없으면 메뉴 이름 두 개다.
  final InlineSpan? line;

  /// 점포명에서 강조할 검색어.
  final String query;

  /// 사진 아래([★ 찜 삭제]).
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final where = whereText(meters, card);
    final second =
        line ??
        (card.menuNames.isEmpty
            ? null
            : TextSpan(text: card.menuNames.take(2).join(', ')));
    return InkWell(
      onTap: () => appNav.push(
        AppScreen.storeMain,
        args: (storeId: store.id, productId: null),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.side,
          vertical: 10,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                StorePhoto(store.isOpen, card.imageUrl, size: 84),
                ?below,
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    highlight(store.name, query, AppText.strong),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (second != null)
                    Text.rich(
                      second,
                      style: AppText.small,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ListenableBuilder(
                    listenable: favorites,
                    builder: (_, _) {
                      final n = favorites.count(store.id, store.favorites);
                      return Text.rich(
                        TextSpan(
                          children: [
                            const WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: Icon(
                                Icons.star,
                                size: 14,
                                color: AppColors.tabOff,
                              ),
                            ),
                            TextSpan(text: ' $n  주문수 : ${store.orders}'),
                          ],
                        ),
                        style: AppText.small,
                        semanticsLabel: '찜 $n, 주문수 ${store.orders}',
                      );
                    },
                  ),
                  if (where != null)
                    Text.rich(
                      TextSpan(
                        children: [
                          const WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Icon(
                              Icons.place,
                              size: 14,
                              color: AppColors.tabOff,
                            ),
                          ),
                          TextSpan(text: ' $where'),
                        ],
                      ),
                      style: AppText.small,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 점포 사진. 준비중이면 사진 위에 「준비중」, 사진이 없으면 글자만(F-STRLST · F-STRSCH).
class StorePhoto extends StatelessWidget {
  const StorePhoto(this.isOpen, this.url, {super.key, required this.size});

  final bool isOpen;
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppSpace.radius),
    child: SizedBox.square(
      dimension: size,
      child: isOpen
          ? AppPhoto(url)
          : url == null
          ? const ColoredBox(
              color: AppColors.soft,
              child: Center(child: Text('준비중', style: AppText.strong)),
            )
          : Stack(
              fit: StackFit.expand,
              children: [
                AppPhoto(url),
                // ponytail: 색 · 어둡기는 대략값, 디자인 가이드가 나오면 맞춘다.
                ColoredBox(
                  color: Colors.black.withValues(alpha: 0.45),
                  child: Center(
                    child: Text(
                      '준비중',
                      style: AppText.strong.copyWith(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
    ),
  );
}
