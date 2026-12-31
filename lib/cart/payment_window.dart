import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../api/api_client.dart';
import '../navigation/app_nav.dart';

/// 결제창. [fields] 를 이니시스 결제 JS 에 넘기고, 인증 결과 화면(P_NEXT_URL)을 다 불러오면 [onReturned] 를,
/// 결제창을 불러오지 못하면 [onFailed] 를 부른다.
typedef PaymentWindowBuilder = Widget Function(
  Map<String, String> fields, {
  required VoidCallback onReturned,
  required void Function(String message) onFailed,
});

/// 실제 앱은 웹뷰 결제창을 쓴다. 시험은 가짜로 바꿔 끼운다.
PaymentWindowBuilder paymentWindow = (
  fields, {
  required onReturned,
  required onFailed,
}) => InicisWindow(fields, onReturned: onReturned, onFailed: onFailed);

/// 이니시스 결제 JS. 결제창 주소는 이 JS 가 정한다(서버 문서 「흐름」).
const inicisScript = 'https://paypro.inicis.com/std/payment/js/INIPayPro_v2.js';

/// 서버가 P_NEXT_URL 로 주는 인증 결과 경로(whale-erp-api `INICIS_RETURN_PATH`).
const inicisReturnPath = '/pickup/payments/inicis/return';

/// 결제창 페이지 — 칸을 숨긴 form 에 넣고, JS 를 불러온 뒤 `INIPayPro.pay(form)` 을 부른다.
/// 모바일(P_DEVICE_TYPE=MOBILE)이면 JS 가 이 form 을 결제창 주소로 그 자리에서 보낸다.
@visibleForTesting
String inicisPage(Map<String, String> fields) {
  const esc = HtmlEscape();
  final inputs = [
    for (final MapEntry(:key, :value) in fields.entries)
      '<input type="hidden" name="${esc.convert(key)}" value="${esc.convert(value)}">',
  ].join();
  return '<!DOCTYPE html><html><head><meta charset="utf-8">'
      '<meta name="viewport" content="width=device-width, initial-scale=1">'
      '<script src="$inicisScript" charset="UTF-8"></script></head><body>'
      '<form id="pay" method="POST" accept-charset="UTF-8">$inputs</form>'
      '<script>window.addEventListener("load", function () {'
      ' INIPayPro.pay(document.getElementById("pay")); });</script>'
      '</body></html>';
}

/// 웹뷰가 열지 않고 앱 밖으로 넘길 주소인지 — http · https · 빈 화면이 아니면 카드사 · 간편결제 앱 주소다.
@visibleForTesting
bool isAppUrl(String url) {
  final scheme = Uri.tryParse(url)?.scheme ?? '';
  return !{'http', 'https', 'about', 'data', 'javascript'}.contains(scheme);
}

/// 인증 결과 화면인지(P_NEXT_URL).
@visibleForTesting
bool isReturnUrl(String url) => Uri.tryParse(url)?.path == inicisReturnPath;

const _payApp = MethodChannel('kr.co.whaleerp.pickup/payapp');

/// 카드사 · 간편결제 앱을 연다. Android 는 intent:// 를 앱 채널이 열고, iOS 는 앱 스킴을 그대로 연다.
Future<bool> openPayApp(String url) async {
  try {
    if (Platform.isAndroid) {
      return await _payApp.invokeMethod<bool>('open', {'url': url}) ?? false;
    }
    return await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  } on Object catch (e) {
    debugPrint('openPayApp: $e');
    return false;
  }
}

/// 이니시스 결제창 웹뷰(이니시스 매뉴얼 「앱 웹뷰 연동」). 쿠키 · 서드파티 쿠키를 받고 User-Agent 는 바꾸지 않는다.
/// 인증 결과 화면은 다 불러온 뒤에 알린다 — 이동을 가로채면 인증 결과가 서버에 오지 않는다(서버 문서 「앱이 지킬 것」).
class InicisWindow extends StatefulWidget {
  const InicisWindow(
    this.fields, {
    super.key,
    required this.onReturned,
    required this.onFailed,
  });

  final Map<String, String> fields;
  final VoidCallback onReturned;
  final void Function(String message) onFailed;

  @override
  State<InicisWindow> createState() => _InicisWindowState();
}

class _InicisWindowState extends State<InicisWindow> {
  late final WebViewController _web;
  bool _ended = false;

  @override
  void initState() {
    super.initState();
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            if (!isAppUrl(request.url)) return NavigationDecision.navigate;
            openPayApp(request.url).then((opened) {
              if (!opened) appNav.toast('결제 앱을 열지 못했습니다.');
            });
            return NavigationDecision.prevent;
          },
          onPageFinished: (url) {
            if (_ended || !isReturnUrl(url)) return;
            _ended = true;
            widget.onReturned();
          },
          onWebResourceError: (error) {
            // 결제창 페이지 자체를 불러오지 못했을 때만 끝낸다. 광고 · 이미지 같은 하위 요청 실패는 넘긴다.
            if (_ended || error.isForMainFrame != true) return;
            _ended = true;
            widget.onFailed('결제창을 불러오지 못했습니다.');
          },
        ),
      );
    _setUp();
  }

  Future<void> _setUp() async {
    final platform = _web.platform;
    if (platform is AndroidWebViewController) {
      // 결과 주소가 https 여도 결제창 안의 카드사 화면이 섞인 콘텐츠를 쓸 수 있다(매뉴얼 권장).
      await platform.setMixedContentMode(MixedContentMode.alwaysAllow);
      final cookies = WebViewCookieManager().platform;
      if (cookies is AndroidWebViewCookieManager) {
        await cookies.setAcceptThirdPartyCookies(platform, true);
      }
    }
    await _web.loadHtmlString(inicisPage(widget.fields), baseUrl: apiUrl);
  }

  @override
  Widget build(BuildContext context) => WebViewWidget(controller: _web);
}
