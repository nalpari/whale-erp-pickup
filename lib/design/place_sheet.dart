import 'package:flutter/material.dart';

import '../navigation/app_nav.dart';
import '../navigation/screens.dart';
import '../widgets/app_theme.dart';
import '../widgets/buttons.dart';
import '../widgets/keep_words.dart';
import '../widgets/layer_sheet.dart';
import '../widgets/small_button.dart';
import 'sample_stores.dart';
import 'screens/address_screen.dart';
import 'store_parts.dart';

/// 위치 버튼에 그대로 보이는 글자라 주소와 같은 자리에 넣는다.
const currentPlace = '현재위치 사용 중';

/// 기준 위치와 저장한 주소, 찜한 점포. 홈 · 검색하기 · 즐겨찾기 · 매장이 함께 본다.
class PlaceBook extends ChangeNotifier {
  PlaceBook(this._current, List<String> saved, {List<SampleStore>? favorites})
    : _saved = [...saved],
      _first = favorites ?? sampleFavorites;

  String? _current;
  final List<String> _saved;

  /// 처음부터 찜한 점포. 예시 점포의 찜 수에 이미 들어 있다.
  final List<SampleStore> _first;
  late final _favorites = [..._first];

  /// 주소이거나 [currentPlace] 이고, 없으면 정한 적이 없는 상태다.
  String? get current => _current;
  List<String> get saved => List.unmodifiable(_saved);

  /// 최근에 찜한 것부터.
  List<SampleStore> get favorites => List.unmodifiable(_favorites);

  bool isFavorite(SampleStore store) => _has(_favorites, store);

  /// 찜하면 바로 하나 늘고 빼면 하나 준다(FAV-07).
  int favoriteCount(SampleStore store) =>
      store.favorites +
      (isFavorite(store) ? 1 : 0) -
      (_has(_first, store) ? 1 : 0);

  void toggleFavorite(SampleStore store) {
    if (isFavorite(store)) {
      _favorites.removeWhere((s) => s.name == store.name);
    } else {
      _favorites.insert(0, store);
    }
    notifyListeners();
  }

  static bool _has(List<SampleStore> list, SampleStore store) =>
      list.any((s) => s.name == store.name);

  void select(String place) {
    _current = place;
    notifyListeners();
  }

  /// 검색한 주소를 기준 위치로 하고 저장한다. 같은 주소가 있으면 그 주소를 쓴다.
  /// 5개가 찬 뒤의 처리는 정하지 않아 아무것도 바꾸지 않고 false 를 준다.
  bool add(String address) {
    String plain(String s) => s.replaceAll(' ', '');
    for (final p in _saved) {
      if (plain(p) == plain(address)) {
        select(p);
        return true;
      }
    }
    if (_saved.length >= maxPlaces) return false;
    _saved.add(address);
    select(address);
    return true;
  }
}

/// [주소 검색]을 눌렀다는 표시.
const _search = '주소 검색';

/// 위치 설정 시트를 띄운다. 위치를 정했으면 true.
Future<bool> choosePlace(PlaceBook book) async {
  final picked = await appNav.layerSheet<String>(
    _PlaceSheet(places: book.saved, selected: book.current),
  );
  if (picked == null) return false;
  if (picked != _search) {
    book.select(picked);
    return true;
  }
  final address = await appNav.push<String>(
    AppScreen.addressSearch,
    args: const BackScope(
      screen: AppScreen.addressSearch,
      child: AddressSampleScreen(),
    ),
  );
  return address != null && book.add(address);
}

/// 위치 설정 시트(Figma 2094:2889 주소 없음 · 2094:2976 주소 있음).
class _PlaceSheet extends StatelessWidget {
  const _PlaceSheet({required this.places, required this.selected});

  final List<String> places;
  final String? selected;

  static const _guide = '선택한 위치에서 가까운 매장을 보여 줍니다.';

  @override
  Widget build(BuildContext context) => LayerSheet(
    title: '위치 설정',
    // 수정 화면은 시안이 아직 없다.
    action: places.isEmpty ? null : const SmallButton.line('수정', onTap: noop),
    bottom: Row(
      spacing: AppSpace.buttons,
      children: [
        Expanded(
          child: AppButton.look(
            '현재 위치 사용',
            ButtonLook.dark,
            onTap: () => appNav.close(currentPlace),
          ),
        ),
        Expanded(
          child: AppButton.look(
            '주소 검색',
            ButtonLook.active,
            onTap: () => appNav.close(_search),
          ),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: places.isEmpty
              ? const EdgeInsets.symmetric(vertical: 42 - itemTrim)
              : const EdgeInsets.only(top: 24 - itemTrim),
          child: KeepWordsText(
            _guide,
            textAlign: places.isEmpty ? TextAlign.center : null,
            style: AppText.item.copyWith(
              fontWeight: FontWeight.w500,
              color: AppColors.sub,
            ),
          ),
        ),
        for (final (i, place) in places.indexed)
          PlaceRow(
            place,
            selected: place == selected,
            above: i == 0
                ? PlaceBeside.text
                : places[i - 1] == selected
                ? PlaceBeside.box
                : PlaceBeside.row,
            below: i == places.length - 1
                ? PlaceBeside.text
                : places[i + 1] == selected
                ? PlaceBeside.box
                : PlaceBeside.row,
            onTap: () => appNav.close(place),
          ),
        // 마지막 줄과 버튼 사이는 34 다. 줄이 가진 만큼을 뺀다.
        if (places.isNotEmpty) const SizedBox(height: 34 - 24 + itemTrim),
      ],
    ),
  );
}
