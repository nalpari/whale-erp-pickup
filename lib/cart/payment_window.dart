import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher_string.dart';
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
      // JS 를 불러오지 못했거나 결제창을 열다 오류가 나면 앱에 알린다(빈 화면에 갇히지 않게).
      '<script src="$inicisScript" charset="UTF-8"'
      ' onerror="$_channel.postMessage(\'failed\')"></script></head><body>'
      '<form id="pay" method="POST" accept-charset="UTF-8">$inputs</form>'
      '<script>window.addEventListener("load", function () {'
      ' try { if (typeof INIPayPro === "undefined") throw 0;'
      ' INIPayPro.pay(document.getElementById("pay")); }'
      ' catch (e) { $_channel.postMessage("failed"); } });</script>'
      '</body></html>';
}

/// 결제창 페이지가 앱에 알리는 이름.
const _channel = 'PickupPay';

/// 웹뷰가 열지 않고 앱 밖으로 넘길 주소인지 — 웹 주소가 아니면 카드사 · 간편결제 앱 주소다.
@visibleForTesting
bool isAppUrl(String url) {
  final scheme = Uri.tryParse(url)?.scheme ?? '';
  return !{
    'http',
    'https',
    'about',
    'data',
    'javascript',
    'blob',
    'file',
  }.contains(scheme);
}

/// 인증 결과 화면인지 — 서버가 결제창 칸에 넣은 P_NEXT_URL 과 스킴 · 호스트 · 포트 · 경로가 모두 같아야 한다.
/// 다른 호스트의 같은 경로로 가도 결과로 보지 않는다. P_NEXT_URL 이 없으면(옛 서버) 경로 끝부분으로 본다.
@visibleForTesting
bool isReturnUrl(String url, {String? nextUrl}) {
  final u = Uri.tryParse(url);
  if (u == null) return false;
  final next = nextUrl == null ? null : Uri.tryParse(nextUrl);
  if (next == null) return u.path.endsWith(inicisReturnPath);
  return u.scheme == next.scheme &&
      u.host == next.host &&
      u.port == next.port &&
      u.path == next.path;
}

/// 결제창 오류 가운데 실패로 보지 않을 것 — iOS 가 다음 이동에 밀린 이동(-999)과 앱 스킴으로 넘긴 이동(102)을
/// 메인 프레임 오류로 보낸다. 결제가 이어지는 중이다.
@visibleForTesting
bool isIgnoredError(int code) => code == -999 || code == 102;

const _payApp = MethodChannel('kr.co.whaleerp.pickup/payapp');

/// 카드사 · 간편결제 앱을 연다. Android 는 intent:// 를 앱 채널이 열고, iOS 는 앱 스킴을 그대로 연다.
Future<bool> openPayApp(String url) async {
  try {
    if (Platform.isAndroid) {
      return await _payApp.invokeMethod<bool>('open', {'url': url}) ?? false;
    }
    // 받은 주소를 그대로 넘긴다 — Uri 로 바꾸면 ispmobile://TID=… 의 거래번호가 소문자로 바뀐다.
    return await launchUrlString(url, mode: LaunchMode.externalApplication);
  } on Object catch (e) {
    // 주소에 거래번호가 있어 기기 로그에 남기지 않는다.
    debugPrint('openPayApp: ${e.runtimeType}');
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

  /// 아직 우리가 만든 결제창 페이지에 있는지. 결제창(이니시스 · 카드사) 주소로 넘어가면 그 뒤로는 앱 채널의 알림을
  /// 받지 않는다 — 다른 페이지가 같은 이름을 불러 결제를 실패로 끝내지 못하게.
  bool _onOurPage = true;

  /// 지금 불러오는 화면 주소. 하위 요청(스크립트 · 그림)의 HTTP 오류와 가른다.
  String? _currentUrl;

  /// 화면이 시작되기 전에 온 HTTP 오류 주소. Android 는 오류가 `onPageStarted` 보다 먼저 온다.
  String? _earlyHttpError;

  @override
  void initState() {
    super.initState();
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        _channel,
        onMessageReceived: (message) {
          if (!mounted || !_onOurPage || message.message != 'failed') return;
          _failed('결제창을 불러오지 못했습니다.');
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            if (!isAppUrl(request.url)) return NavigationDecision.navigate;
            // 결제 앱도 마켓도 열지 못하면 결제창이 더 나아가지 않는다 — 뒤로가기가 막혀 있어 실패로 넘긴다.
            openPayApp(request.url).then((opened) {
              if (!opened) _failed('결제 앱을 열지 못했습니다.');
            });
            return NavigationDecision.prevent;
          },
          onPageStarted: (url) {
            if (!mounted) return;
            _currentUrl = _same(url);
            if (_earlyHttpError != null && _earlyHttpError == _currentUrl) {
              _earlyHttpError = null;
              _leave(url);
              return;
            }
            if (Uri.tryParse(url)?.host != Uri.tryParse(apiUrl)?.host) {
              _onOurPage = false;
            }
          },
          // 카드사 · 결제창 화면이 4xx · 5xx 를 주면 오류 화면에 머물러 나갈 수 없다 — 하위 요청이 아닌 화면 자체의 오류면
          // 끝낸다. 결제창으로 넘어간 뒤면 인증이 서버에 갔을 수 있어 결과를 묻는다.
          // iOS 플러그인은 요청 주소를 주지 않아 Android 에서만 동작한다. iOS 는 머리줄 [닫기]로 나간다.
          onHttpError: (error) {
            final code = error.response?.statusCode ?? 0;
            final url = error.request?.uri.toString();
            if (!mounted || _ended || code < 400 || url == null) return;
            if (_same(url) == _currentUrl) return _leave(url);
            // 화면이 시작되기 전에 왔을 수 있다 — 시작될 때 비교한다.
            _earlyHttpError = _same(url);
          },
          onPageFinished: (url) {
            if (!mounted) return;
            if (_ended || !isReturnUrl(url, nextUrl: _nextUrl)) return;
            _ended = true;
            widget.onReturned();
          },
          onWebResourceError: (error) {
            if (!mounted) return;
            // 결제창 페이지 자체를 불러오지 못했을 때만 끝낸다. 광고 · 이미지 같은 하위 요청 실패는 넘긴다.
            if (_ended || error.isForMainFrame != true) return;
            if (isIgnoredError(error.errorCode)) return;
            // 인증 결과 화면을 받다 끊겼으면 서버는 이미 승인했을 수 있다 — 실패로 두면 [다른 수단으로 결제]로
            // 두 번 결제될 수 있어 결과를 묻는다.
            _leave(error.url);
          },
        ),
      );
    _setUp();
  }

  String? get _nextUrl => widget.fields['P_NEXT_URL'];

  /// 주소를 같은 모양으로 맞춘다(오류와 화면 시작이 주는 주소의 표기가 다를 수 있다).
  static String _same(String url) => Uri.tryParse(url)?.toString() ?? url;

  /// 화면을 더 보일 수 없다. 우리 결제창 페이지에서 난 오류면 결제창을 열지 못한 것이고, 인증 결과 화면이거나 결제창으로
  /// 넘어간 뒤면(iOS 는 웹뷰가 끝나면 주소 없이 온다) 인증이 서버에 갔을 수 있어 실패로 보이기 전에 결과를 묻는다
  /// — 실패로 보이면 [다른 수단으로 결제]로 두 번 결제될 수 있다.
  void _leave(String? url) {
    if (_ended || !mounted) return;
    if (_onOurPage && !isReturnUrl(url ?? '', nextUrl: _nextUrl)) {
      return _failed('결제창을 불러오지 못했습니다.');
    }
    _ended = true;
    widget.onReturned();
  }

  void _failed(String message) {
    if (_ended || !mounted) return;
    _ended = true;
    widget.onFailed(message);
  }

  /// 웹뷰 설정이나 페이지 불러오기가 플랫폼 오류로 실패해도 빈 결제창에 갇히지 않게 실패로 넘긴다.
  Future<void> _setUp() async {
    try {
      await _prepare();
    } on Object catch (e) {
      debugPrint('InicisWindow: $e');
      if (mounted) _failed('결제창을 불러오지 못했습니다.');
    }
  }

  Future<void> _prepare() async {
    // 결제창의 확인 · 안내 창(취소 확인 등)을 앱의 팝업으로 보인다 — iOS 웹뷰는 처리기가 없으면 띄우지 않는다.
    await _web.setOnJavaScriptAlertDialog(
      (request) => appNav.alert(request.message),
    );
    await _web.setOnJavaScriptConfirmDialog(
      (request) => appNav.confirm(request.message),
    );
    final platform = _web.platform;
    if (platform is AndroidWebViewController) {
      // 결과 주소가 https 여도 결제창 안의 카드사 화면이 섞인 콘텐츠를 쓸 수 있다 — 이니시스 매뉴얼이 Android 웹뷰에
      // MIXED_CONTENT_ALWAYS_ALLOW 를 권장한다. 실제 결제 확인 때 막아도 되는지 PG 와 확인한다.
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
