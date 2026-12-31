import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../store/store_models.dart' show Json;
import '../widgets/pay_box.dart';
import 'order_api.dart';

/// 결제가 승인된 주문(API `PaidOrderDto`, S-OCAPPR).
class PaidOrder {
  PaidOrder.fromJson(Json j)
    : orderId = j['orderId'] as int,
      orderNumber = j['orderNumber'] as String,
      pickupNumber = j['pickupNumber'] as int,
      arrivalAt = DateTime.parse(j['arrivalAt'] as String);

  final int orderId;
  final String orderNumber;

  /// 「#23」처럼 앞자리 0 없이 보인다(PL ORD-16).
  final int pickupNumber;

  /// 도착 예정 시각 = 결제 시각 + 선택한 분.
  final DateTime arrivalAt;
}

/// 결제 결과(API `PaymentOutcomeDto`). [paid] · [failed] 는 끝났고, 둘 다 아니면 잠시 뒤 다시 묻는다.
class PaymentOutcome {
  PaymentOutcome.fromJson(Json j)
    : status = j['status'] as String,
      paid = j['order'] == null ? null : PaidOrder.fromJson(j['order'] as Json),
      code = j['code'] as String?,
      message = j['message'] as String?;

  final String status;
  final PaidOrder? paid;
  final String? code;
  final String? message;

  bool get isPaid => status == 'PAID';
  bool get isFailed => status == 'FAILED';
}

/// 결제 전 확인에 걸려 주문을 만들지 않았다(409 `ORDER_CHECK_FAILED`). 걸린 것은 [check] 에 있다.
class OrderCheckFailed implements Exception {
  const OrderCheckFailed(this.check);

  final OrderCheck check;
}

/// 주문 만들기 · 결제창 · 결제 결과 · 주문 버리기 API(S-PYCHCK · S-PYAPPR · S-PYFAIL).
abstract final class PaymentApi {
  /// [동의하고 결제] — 결제 대기 주문을 만든다. 서버가 그 회원의 앞 결제 대기 주문을 버린다.
  static Future<({int orderId, int paymentAmount})> create(Json request) async {
    final Object? res;
    try {
      res = await api.post('/pickup/me/orders', request);
    } on ApiException catch (e) {
      final check = e.body?['check'];
      if (e.code == 'ORDER_CHECK_FAILED' && check is Json) {
        throw OrderCheckFailed(_parse(check, OrderCheck.fromJson));
      }
      rethrow;
    }
    return _parse(
      res,
      (j) => (
        orderId: j['orderId'] as int,
        paymentAmount: j['paymentAmount'] as int,
      ),
    );
  }

  /// 결제창을 열 칸. [다시 시도] · [다른 수단으로 결제]도 새 시도다.
  static Future<Map<String, String>> start(
    int orderId,
    PayMethod method,
  ) async => _parse(
    await api.post('/pickup/me/orders/$orderId/payments', {
      'method': method.code,
    }),
    (j) => {
      for (final MapEntry(:key, :value) in (j['fields'] as Json).entries)
        key: value as String,
    },
  );

  static Future<PaymentOutcome> outcome(int orderId) async => _parse(
    await api.get('/pickup/me/orders/$orderId/payment'),
    PaymentOutcome.fromJson,
  );

  /// 결제 실패 화면의 [주문 취소] — 결제 대기 주문만 버린다. 이미 버렸어도 된다.
  static Future<void> abandon(int orderId) =>
      api.post('/pickup/me/orders/$orderId/abandon', const <String, Object>{});

  static T _parse<T>(Object? res, T Function(Json) read) {
    try {
      return read(res! as Json);
    } catch (e, st) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: e, stack: st, library: 'PaymentApi'),
      );
      throw const ApiException(0, ApiClient.failMessage);
    }
  }
}
