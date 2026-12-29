import 'dart:async';

import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../navigation/app_nav.dart';
import '../navigation/screen_frame.dart';
import '../navigation/screens.dart';
import '../widgets/app_theme.dart';
import '../widgets/keep_words.dart';
import '../widgets/motion.dart';
import '../widgets/small_button.dart';
import '../widgets/store_list.dart';
import 'home_models.dart';
import 'location.dart';

/// 주소검색 풀팝업(F-LOCSET). 선택한 주소를 기기에 저장하고 [Place] 를 돌려준다.
class AddressSearchScreen extends StatefulWidget {
  const AddressSearchScreen({super.key});

  /// 입력을 멈춘 뒤 부를 때까지. 서버는 같은 IP 에 분당 30건까지 받는다.
  static const debounce = Duration(milliseconds: 400);

  @override
  State<AddressSearchScreen> createState() => _AddressSearchScreenState();
}

class _AddressSearchScreenState extends State<AddressSearchScreen> {
  Timer? _timer;
  String _keyword = '';
  final _items = <AddressItem>[];
  int _total = 0;
  int _page = 0;
  bool _loading = false;
  String? _error;
  bool _picking = false;
  int _req = 0;
  final _input = TextEditingController();

  @override
  void dispose() {
    _timer?.cancel();
    _input.dispose();
    super.dispose();
  }

  /// 키보드의 [검색] · 돋보기는 기다리는 중인 검색을 바로 부른다.
  /// 이미 부른 검색어는 다시 부르지 않는다(이미 받은 다음 쪽도 그대로).
  void _searchNow() {
    final waiting = _timer?.isActive ?? false;
    // 첫 쪽을 불러오지 못했으면 다시 부른다.
    final failed = _keyword.isNotEmpty && _items.isEmpty && _error != null;
    if (!waiting && !failed) return;
    _timer?.cancel();
    _load(fresh: true);
  }

  void _onChanged(String text) {
    _timer?.cancel();
    final keyword = text.trim();
    // 앞 검색 결과는 곧바로 비운다 — 기다리는 동안 앞 결과를 누르지 못하게.
    _req++;
    final short = keyword.length < 2;
    setState(() {
      _keyword = short ? '' : keyword;
      _items.clear();
      _loading = !short;
      _error = null;
    });
    // 2글자 미만은 부르지 않는다.
    if (short) return;
    _timer = Timer(AddressSearchScreen.debounce, () => _load(fresh: true));
  }

  /// [fresh] 면 첫 쪽부터, 아니면 다음 10건. 늦게 온 앞 요청의 응답은 버린다.
  Future<void> _load({bool fresh = false}) async {
    if (_loading && !fresh) return;
    final req = ++_req;
    final page = fresh ? 1 : _page + 1;
    setState(() {
      _loading = true;
      _error = null;
      if (fresh) _items.clear();
    });
    try {
      final r = await HomeApi.searchAddress(_keyword, page);
      if (!mounted || req != _req) return;
      setState(() {
        _items.addAll(r.items);
        _total = r.total;
        _page = page;
      });
    } on ApiException catch (e) {
      if (mounted && req == _req) setState(() => _error = e.message);
    } finally {
      if (mounted && req == _req) setState(() => _loading = false);
    }
  }

  Future<void> _pick(AddressItem item) async {
    setState(() => _picking = true);
    try {
      final c = await HomeApi.coordinates(item);
      final place = Place.address(item.roadAddress, c.lat, c.lng);
      // 저장하지 못해도 이번에는 그 주소를 쓴다.
      await LocationStore.saveAddress(place).catchError(
        (Object e, StackTrace st) => reportLocationError(e, st, 'saveAddress'),
      );
      appNav.close(place);
    } on ApiException catch (e) {
      // 좌표를 찾지 못하면 기준 위치를 바꾸지 않는다.
      appNav.toast(e.message);
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  Widget build(BuildContext context) => ScreenFrame(
    screen: AppScreen.addressSearch,
    background: Colors.white,
    busy: _picking,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.edge,
            22,
            AppSpace.edge,
            28,
          ),
          child: SearchInput(
            controller: _input,
            label: '주소 검색어',
            hint: '도로명, 지번, 건물명으로 찾습니다.',
            outlined: true,
            autofocus: true,
            onSearch: _searchNow,
            onChanged: _onChanged,
          ),
        ),
        // 검색칸과 결과 사이 회색 띠(가이드의 묶음 사이 10).
        const ColoredBox(color: AppColors.page, child: SizedBox(height: 10)),
        Expanded(child: _body()),
      ],
    ),
  );

  Widget _body() {
    if (_keyword.isEmpty) return const _Examples();
    if (_items.isEmpty) {
      return ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(AppSpace.edge, 22, AppSpace.edge, 0),
        children: [
          if (_loading)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error case final error?)
            _Retry(error, onTap: () => _load(fresh: true))
          else ...[
            ResultCount(0, '건'),
            const SizedBox(height: 22),
            const EmptyStores(EmptyStores.none),
          ],
        ],
      );
    }
    final more = _items.length < _total;
    return ListView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(AppSpace.edge, 22, AppSpace.edge, 0),
      itemCount: _items.length + 2,
      itemBuilder: (_, i) {
        if (i == 0) return ResultCount(_total, '건');
        if (i == _items.length + 1) {
          if (_error case final error?) {
            return _Retry(error, onTap: _load);
          }
          if (more) {
            // 목록 끝이 보이면(한 화면에 다 들어가도) 다음 10건을 이어 받는다.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _load();
            });
          }
          return more
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                )
              : const SizedBox(height: 32);
        }
        final a = _items[i - 1];
        final building = a.buildingName.isNotEmpty;
        return Tappable(
          onTap: () => _pick(a),
          child: AddressRow(
            building ? a.buildingName : a.roadAddress,
            building ? a.roadAddress : a.jibunAddress,
            last: i == _items.length && !more,
          ),
        );
      },
    );
  }
}

/// 불러오지 못했을 때의 안내와 [다시 시도].
class _Retry extends StatelessWidget {
  const _Retry(this.message, {required this.onTap});

  final String message;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Column(
      spacing: 8,
      children: [
        KeepWordsText(
          message,
          textAlign: TextAlign.center,
          style: AppText.item,
        ),
        SmallButton.line('다시 시도', onTap: onTap),
      ],
    ),
  );
}

/// 검색 예시(F-LOCSET 화면 표시).
class _Examples extends StatelessWidget {
  const _Examples();

  static const _examples = [
    ('도로명 + 건물번호', '판교역로146번길 20'),
    ('지역명 + 번지', '백현동 541'),
    ('지역명 + 건물명', '판교 현대백화점'),
  ];

  @override
  Widget build(BuildContext context) => ListView(
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    padding: const EdgeInsets.fromLTRB(AppSpace.edge, 22, AppSpace.edge, 32),
    children: [
      Semantics(header: true, child: const LinedTitle(TextSpan(text: '검색 예시'))),
      for (final (i, (title, example)) in _examples.indexed)
        MergeSemantics(
          child: AddressRow(
            title,
            '예: $example',
            last: i == _examples.length - 1,
          ),
        ),
    ],
  );
}
