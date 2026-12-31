import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/cart/payment_window.dart';

void main() {
  test('결제창 페이지는 칸을 숨긴 form 에 넣고 이니시스 JS 로 결제창을 연다', () {
    final html = inicisPage({
      'P_MID': 'INIpayTest',
      'P_GOODS': '아메리카노 "외" <1>건 & 라떼',
    });
    expect(html, contains('<script src="$inicisScript"'));
    expect(
      html,
      contains('<form id="pay" method="POST" accept-charset="UTF-8">'),
    );
    expect(
      html,
      contains('<input type="hidden" name="P_MID" value="INIpayTest">'),
    );
    // 값에 든 따옴표 · 꺾쇠 · & 는 HTML 로 바꿔 form 이 깨지지 않는다.
    expect(html, contains('&quot;외&quot; &lt;1&gt;건 &amp; 라떼'));
    expect(html, contains('INIPayPro.pay(document.getElementById("pay"))'));
  });

  test('http · https · 빈 화면이 아니면 카드사 · 간편결제 앱 주소다', () {
    for (final url in [
      'intent://pay#Intent;scheme=kakaotalk;package=com.kakao.talk;end',
      'ispmobile://TID=123',
      'kakaotalk://kakaopay/pg?url=x',
      'supertoss://pay',
    ]) {
      expect(isAppUrl(url), isTrue, reason: url);
    }
    for (final url in [
      'https://mobile.inicis.com/payauth',
      'http://example.test',
      'about:blank',
    ]) {
      expect(isAppUrl(url), isFalse, reason: url);
    }
  });

  test('인증 결과 화면은 서버의 P_NEXT_URL 경로다', () {
    expect(
      isReturnUrl(
        'https://api-dev.whaleerp.co.kr/pickup/payments/inicis/return',
      ),
      isTrue,
    );
    expect(isReturnUrl('https://mobile.inicis.com/smart/payment/'), isFalse);
    // 서버 바깥 주소에 경로 앞부분이 있어도 맞다.
    expect(
      isReturnUrl('https://example.test/api/pickup/payments/inicis/return'),
      isTrue,
    );
  });

  test('P_NEXT_URL 이 있으면 스킴 · 호스트 · 포트 · 경로가 모두 같아야 결과 화면이다', () {
    const next = 'https://api-dev.whaleerp.co.kr/pickup/payments/inicis/return';
    expect(isReturnUrl(next, nextUrl: next), isTrue);
    expect(
      isReturnUrl(
        'https://evil.test/pickup/payments/inicis/return',
        nextUrl: next,
      ),
      isFalse,
    );
    expect(
      isReturnUrl(
        'http://api-dev.whaleerp.co.kr/pickup/payments/inicis/return',
        nextUrl: next,
      ),
      isFalse,
    );
  });

  test('iOS 의 이동 취소(-999) · 앱으로 넘긴 이동(102)은 실패로 보지 않는다', () {
    expect(isIgnoredError(-999), isTrue);
    expect(isIgnoredError(102), isTrue);
    expect(isIgnoredError(-1009), isFalse);
  });

  test('blob · file 은 웹 주소라 앱 밖으로 넘기지 않는다', () {
    expect(isAppUrl('blob:https://mobile.inicis.com/x'), isFalse);
    expect(isAppUrl('file:///x.html'), isFalse);
  });

  test('JS 를 불러오지 못하거나 결제창을 열다 오류가 나면 앱에 알린다', () {
    final html = inicisPage({'P_MID': 'INIpayTest'});
    expect(html, contains("onerror=\"PickupPay.postMessage('failed')\""));
    expect(html, contains('typeof INIPayPro === "undefined"'));
    expect(html, contains('PickupPay.postMessage("failed")'));
  });
}
