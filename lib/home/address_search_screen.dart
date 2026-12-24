import 'dart:async';

import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../navigation/app_nav.dart';
import '../navigation/screen_frame.dart';
import '../navigation/screens.dart';
import '../widgets/app_theme.dart';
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

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onChanged(String text) {
    _timer?.cancel();
    final keyword = text.trim();
    // 2글자 미만은 부르지 않는다.
    if (keyword.length < 2) {
      _req++;
      setState(() {
        _keyword = '';
        _items.clear();
        _loading = false;
        _error = null;
      });
      return;
    }
    _timer = Timer(AddressSearchScreen.debounce, () {
      _keyword = keyword;
      _load(fresh: true);
    });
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
          padding: const EdgeInsets.all(AppSpace.side),
          child: TextField(
            autofocus: true,
            onChanged: _onChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: '도로명, 지번, 건물명',
              suffixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppSpace.radius),
              ),
            ),
          ),
        ),
        const Divider(height: 8, thickness: 8, color: AppColors.page),
        Expanded(child: _body()),
      ],
    ),
  );

  Widget _body() {
    if (_keyword.isEmpty) return const _Examples();
    if (_items.isEmpty) {
      if (_loading) return const Center(child: CircularProgressIndicator());
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error ?? '검색결과가 없습니다.', style: AppText.body),
            if (_error != null)
              TextButton(
                onPressed: () => _load(fresh: true),
                child: const Text('다시 시도'),
              ),
          ],
        ),
      );
    }
    final more = _items.length < _total;
    return NotificationListener<ScrollNotification>(
      // 목록 끝에 오면 다음 10건을 이어 받는다.
      onNotification: (n) {
        if (more && _error == null && n.metrics.extentAfter < 200) _load();
        return false;
      },
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.side),
        itemCount: _items.length + 2,
        separatorBuilder: (_, i) =>
            i == 0 ? const SizedBox() : const Divider(height: 1),
        itemBuilder: (_, i) {
          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text.rich(
                TextSpan(
                  text: '검색 결과 ',
                  children: [
                    TextSpan(
                      text: '$_total',
                      style: const TextStyle(color: AppColors.primary),
                    ),
                    const TextSpan(text: '건'),
                  ],
                ),
                style: AppText.body,
              ),
            );
          }
          if (i == _items.length + 1) {
            if (_error != null) {
              return TextButton(onPressed: _load, child: const Text('다시 시도'));
            }
            return more
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : const SizedBox(height: 24);
          }
          final a = _items[i - 1];
          final building = a.buildingName.isNotEmpty;
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(vertical: 4),
            title: Text(
              building ? a.buildingName : a.roadAddress,
              style: AppText.strong,
            ),
            subtitle: Text(
              building ? a.roadAddress : a.jibunAddress,
              style: AppText.small,
            ),
            onTap: () => _pick(a),
          );
        },
      ),
    );
  }
}

/// 검색 예시(F-LOCSET 화면 표시).
class _Examples extends StatelessWidget {
  const _Examples();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(AppSpace.side),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('이렇게 검색합니다', style: AppText.strong),
        SizedBox(height: 12),
        Text('도로명 + 건물번호 (예: 판교역로 166)', style: AppText.small),
        Text('지역명 + 번지 (예: 삼평동 681)', style: AppText.small),
        Text('지역명 + 건물명 (예: 분당 주공)', style: AppText.small),
      ],
    ),
  );
}
