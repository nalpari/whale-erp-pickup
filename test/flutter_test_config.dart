import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pickup/api/api_client.dart';
import 'package:flutter/widgets.dart';
import 'package:pickup/cart/cart_state.dart';
import 'package:pickup/cart/payment_window.dart';
import 'package:pickup/favorites/favorite_state.dart';
import 'package:pickup/home/home_location.dart';
import 'package:pickup/home/home_models.dart';
import 'package:pickup/home/location.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_location.dart';

const _emptyCart =
    '{"storeId":null,"lines":[],"totalAmount":null,"notices":[]}';

/// 모든 시험: 기기 저장소는 비어 있고, 위치 권한은 아직 묻지 않았다.
/// 서버는 점포가 없다고 답한다(시험마다 바꿔 끼운다). 기준 위치 · 찜 · 카드도 비운다.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    deviceLocation = FakeLocation();
    homeLocation = HomeLocation();
    favorites = FavoriteState();
    storeCards = StoreCards();
    api = ApiClient(
      'http://t',
      client: MockClient(
        (req) async => req.url.path.contains('/cart')
            ? http.Response(_emptyCart, 200)
            : http.Response('{"items":[],"total":0}', 200),
      ),
    );
    cart.reset();
    // 시험에는 웹뷰가 없어 결제창을 가짜로 둔다.
    paymentWindow = (fields, {required onReturned, required onFailed}) =>
        const Text('결제창');
  });
  await testMain();
}
