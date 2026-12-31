import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../store/store_models.dart' show Json;
import 'cart_models.dart';

/// 앱의 예상 픽업시간 여섯 칸(분). 0 은 「지금」이다. 점포의 도착 최소 시간 이상만 보인다(F-PCKREQ · PL ORD-17).
const pickupMinutes = [0, 5, 10, 15, 20, 30];

String pickupLabel(int minutes) => minutes == 0 ? '지금' : '$minutes분';

/// 결제할 수 있는 가장 적은 금액(원) — 이니시스 결제창의 최소 금액이다. 서버도 같은 값으로 막는다.
const minPaymentAmount = 1000;
const belowMinimumMessage = '1,000원 이상부터 결제할 수 있습니다.';

/// 결제 전 확인 결과(API `OrderCheckDto`, S-PYCHCK).
class OrderCheck {
  OrderCheck.fromJson(Json j)
    : isOrderable = j['isOrderable'] as bool,
      issues = [for (final i in j['issues'] as List) i as String],
      minPickupMinutes = j['minPickupMinutes'] as int,
      paymentAmount = j['paymentAmount'] as int?,
      lines = [
        for (final l in j['lines'] as List)
          (
            productId: (l as Json)['productId'] as int,
            issues: [for (final i in l['issues'] as List) i as String],
          ),
      ];

  final bool isOrderable;

  /// 장바구니 전체가 걸린 까닭(`STORE_NOT_ACCEPTING` · `PICKUP_MINUTES_UNAVAILABLE` · `CART_FULL` 등).
  final List<String> issues;

  /// 점포의 지금 도착 최소 시간(분).
  final int minPickupMinutes;
  final int? paymentAmount;

  /// 보낸 줄 순서 그대로. 줄마다 걸린 까닭(`SOLD_OUT` · `PRICE_CHANGED` · `OPTION_INVALID` 등).
  final List<({int productId, List<String> issues})> lines;

  /// 고객에게 보일 문구. 여럿에 걸리면 모두 한 줄씩 보인다(S-PYCHCK 예외).
  List<String> messages(List<CartLine> sent) {
    final lineIssues = {for (final l in lines) ...l.issues};
    // 서버 장바구니 알림과 같게 같은 이름은 한 번만 쓴다 — 그래야 다시 열기 알림과 한 문구로 합쳐진다.
    final removed = {
      for (final (i, l) in lines.indexed)
        if (l.issues.contains('PRODUCT_REMOVED') && i < sent.length)
          sent[i].productName,
    };
    final known = [
      if (issues.contains('STORE_NOT_ACCEPTING')) '지금은 주문을 받지 않는 점포입니다.',
      if (lineIssues.contains('SOLD_OUT')) '일시품절된 메뉴가 있습니다.',
      if (lineIssues.contains('PRODUCT_UNAVAILABLE')) '지금 주문할 수 없는 메뉴가 있습니다.',
      if (removed.isNotEmpty) '판매하지 않는 메뉴를 장바구니에서 뺐습니다. ${removed.join(', ')}',
      if (lineIssues.contains('PRICE_CHANGED'))
        '가격이 바뀐 메뉴가 있어 결제 금액을 다시 계산했습니다.',
      if (issues.contains('PICKUP_MINUTES_UNAVAILABLE'))
        '선택한 예상 픽업시간은 지금 고를 수 없습니다.', // wording-check-ignore 명세 원문(S-PYCHCK)
      if (lineIssues.contains('OPTION_INVALID') ||
          lineIssues.contains('OPTION_UNAVAILABLE'))
        '옵션을 다시 골라야 하는 메뉴가 있습니다.', // wording-check-ignore 명세 원문(S-PYCHCK)
      if (issues.contains('CART_FULL')) '장바구니가 가득 찼습니다. 최대 20개 항목까지 담을 수 있습니다.',
      if (issues.contains('BELOW_MINIMUM_AMOUNT')) belowMinimumMessage,
      // 0원 · 이니시스 상한(9자리) 초과는 거의 생기지 않아 한 문구로 보인다.
      if (issues.contains('ZERO_AMOUNT') ||
          issues.contains('ABOVE_MAXIMUM_AMOUNT'))
        '결제할 수 없는 금액입니다.',
    ];
    // 앱이 모르는 까닭(서버에 새로 생긴 코드)이 섞여 있으면 기본 문구도 보인다.
    const knownIssues = {
      'STORE_NOT_ACCEPTING',
      'PICKUP_MINUTES_UNAVAILABLE',
      'CART_FULL',
      'ZERO_AMOUNT',
      'BELOW_MINIMUM_AMOUNT',
      'ABOVE_MAXIMUM_AMOUNT',
    };
    const knownLineIssues = {
      'PRODUCT_REMOVED',
      'PRODUCT_UNAVAILABLE',
      'SOLD_OUT',
      'OPTION_UNAVAILABLE',
      'OPTION_INVALID',
      'PRICE_CHANGED',
    };
    final unknown =
        issues.any((i) => !knownIssues.contains(i)) ||
        lineIssues.any((i) => !knownLineIssues.contains(i));
    return [...known, if (unknown || known.isEmpty) ApiClient.failMessage];
  }

  /// 줄에 보일 표시(S-PYCHCK 예외). 없으면 null.
  static String? lineAlert(List<String> issues) {
    if (issues.contains('SOLD_OUT')) return '일시품절';
    if (issues.contains('PRODUCT_UNAVAILABLE')) return '주문 불가';
    if (issues.contains('OPTION_INVALID') ||
        issues.contains('OPTION_UNAVAILABLE')) {
      return '옵션 다시 선택';
    }
    return null;
  }
}

/// 최근 요청사항 한 줄(S-PRNOTE).
typedef RecentNote = ({int requestNoteId, String note});

/// 주문 · 최근 요청사항 API. 응답 모양이 다르면 연결 실패처럼 다시 시도하게 하고 원인을 보고한다.
abstract final class OrderApi {
  /// 결제 전 확인 요청 본문(`OrderRequestDto`). 줄 금액은 앱이 보인 금액이다.
  static Json requestOf(Cart cart, {required int minutes, String? note}) => {
    'storeId': cart.storeId,
    'pickupMinutes': minutes,
    'requestNote': note,
    'lines': [
      for (final l in cart.lines)
        {
          'productId': l.productId,
          'quantity': l.quantity,
          'options': [for (final o in l.options) o.toInput()],
          'shownLineAmount': l.lineAmount,
        },
    ],
  };

  static Future<OrderCheck> check(Json request) async => _parse(
    await api.post('/pickup/me/orders/check', request),
    OrderCheck.fromJson,
  );

  static Future<List<RecentNote>> recentNotes() async => _parse(
    await api.get('/pickup/me/request-notes'),
    (j) => [
      for (final i in j['items'] as List)
        (
          requestNoteId: (i as Json)['requestNoteId'] as int,
          note: i['note'] as String,
        ),
    ],
  );

  static Future<void> deleteNote(int requestNoteId) =>
      api.delete('/pickup/me/request-notes/$requestNoteId');

  static T _parse<T>(Object? res, T Function(Json) read) {
    try {
      return read(res! as Json);
    } catch (e, st) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: e, stack: st, library: 'OrderApi'),
      );
      throw const ApiException(0, ApiClient.failMessage);
    }
  }
}
