import 'package:flutter/widgets.dart';

/// 결제창. [fields] 를 이니시스 결제 JS 에 넘기고, 인증 결과 화면(P_NEXT_URL)을 다 불러오면 [onReturned] 를 부른다.
typedef PaymentWindowBuilder = Widget Function(
  Map<String, String> fields,
  VoidCallback onReturned,
);

/// 실제 앱은 웹뷰 결제창을 쓴다. 시험은 가짜로 바꿔 끼운다.
PaymentWindowBuilder paymentWindow = (_, _) =>
    const Center(child: Text('결제창은 준비 중입니다.'));
