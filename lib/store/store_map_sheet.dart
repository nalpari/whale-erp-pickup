import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../api/api_client.dart';
import '../navigation/app_nav.dart';
import '../widgets/app_theme.dart';
import '../widgets/buttons.dart';
import '../widgets/keep_words.dart';
import '../widgets/layer_sheet.dart';
import '../widgets/small_button.dart';

/// 지도 창에 보일 점포. 점포 정보 · 장바구니가 가진 값으로 만든다.
typedef StoreMapTarget = ({
  int storeId,
  String name,
  String? address,
  double? latitude,
  double? longitude,
});

// 창의 문구(PL-STRINF SIF-03, 2026-12-31 오너 확인 — 안내 문구는 앱대로). 고칠 때는 여기서만 고친다.
const mapFailedText = '지도를 불러오지 못했습니다';
const mapNoCoordinateText = '지도를 표시할 수 없습니다';
const mapOpenKakaoText = '카카오맵에서 보기';

/// 이 시간 안에 지도가 다 그려지지 않으면 불러오기 실패로 본다.
const mapLoadTimeout = Duration(seconds: 10);

/// 점포 지도 창(PL-STRINF SIF-03, Figma 75:2306). 제목 · [닫기] 없이 끌어내리기 · 뒤로가기로 닫는다(NAV-12).
Future<void> showStoreMap(StoreMapTarget store) =>
    appNav.layerSheet<void>(_MapSheet(store));

/// 지도 칸. 위젯 테스트에서는 웹뷰가 돌지 않아 바꿔 끼운다.
/// onGone — 웹뷰 프로세스가 끝나 지도가 사라졌다(iOS). 다 그린 뒤에도 실패로 본다.
typedef StoreMapView = Widget Function(
  Uri page, {
  required VoidCallback onReady,
  required VoidCallback onFail,
  required VoidCallback onGone,
});

StoreMapView storeMapView = _KakaoWebMap.new;

/// 서버의 지도 페이지. 점포 번호만 보내고 이름 · 좌표는 서버가 읽는다. 고객 위치는 보내지 않는다(MBR-46).
Uri mapPageOf(int storeId) =>
    Uri.parse('${api.baseUrl}/pickup/stores/$storeId/map');

/// 창 안에서는 처음 연 지도 페이지만 연다. 카카오 로고 · 저작권 링크를 눌러도 다른 사이트로 가지 않는다.
/// 하위 프레임은 서버 CSP(default-src 'none')가 막는다.
bool allowMapNavigation(Uri page, Uri to, {required bool mainFrame}) =>
    !mainFrame || to.removeFragment() == page;

/// 지도 페이지 자체의 HTTP 오류(404 · 503)만 실패다. 타일 하나의 오류는 보지 않는다.
/// iOS 는 요청 주소 없이 주 프레임 응답의 오류만 알려 준다 — 주소가 없으면 지도 페이지의 오류로 본다.
bool isMapPageError(Uri page, Uri? request) =>
    request == null || request == page;

/// [카카오맵에서 보기] — 카카오맵 앱, 없으면 카카오맵 웹 지도. 좌표가 없으면 주소로 찾는다(SIF-03).
List<Uri> kakaoMapUris(StoreMapTarget s) => switch ((s.latitude, s.longitude)) {
  (final lat?, final lng?) => [
    Uri.parse('kakaomap://look?p=$lat,$lng'),
    Uri.parse(
      'https://map.kakao.com/link/map/${Uri.encodeComponent(s.name)},$lat,$lng',
    ),
  ],
  _ => [
    Uri.parse(
      'https://map.kakao.com/link/search/${Uri.encodeComponent(switch (s.address?.trim()) {
        final a? when a.isNotEmpty => a,
        _ => s.name,
      })}',
    ),
  ],
};

Future<void> openKakaoMap(StoreMapTarget s) async {
  for (final uri in kakaoMapUris(s)) {
    final ok = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    ).catchError(launchFailed);
    if (ok) return;
  }
  appNav.toast('열 수 있는 앱이 없습니다.');
}

/// launchUrl 이 예외로 실패하면 열지 못한 것으로 본다. 점포 정보의 전화 · SNS 도 함께 쓴다.
bool launchFailed(Object e) {
  debugPrint('launchUrl: $e');
  return false;
}

enum _MapState { loading, ready, failed }

class _MapSheet extends StatefulWidget {
  const _MapSheet(this.store);

  final StoreMapTarget store;

  @override
  State<_MapSheet> createState() => _MapSheetState();
}

class _MapSheetState extends State<_MapSheet> {
  var _state = _MapState.loading;
  Timer? _timeout;

  /// [다시 시도]마다 늘린다. 앞 웹뷰가 늦게 보낸 알림이 새 시도를 바꾸지 않게 한다.
  var _attempt = 0;

  bool get _hasPoint =>
      widget.store.latitude != null && widget.store.longitude != null;

  @override
  void initState() {
    super.initState();
    if (_hasPoint) _startTimer();
  }

  @override
  void dispose() {
    _timeout?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timeout?.cancel();
    _timeout = Timer(mapLoadTimeout, _fail);
  }

  void _ready() {
    _timeout?.cancel();
    if (mounted && _state == _MapState.loading) {
      setState(() => _state = _MapState.ready);
    }
  }

  /// 다 그린 뒤의 오류는 보지 않는다.
  void _fail() {
    _timeout?.cancel();
    if (mounted && _state == _MapState.loading) {
      setState(() => _state = _MapState.failed);
    }
  }

  /// 웹뷰 프로세스가 끝나면 빈 칸만 보이므로 다 그린 뒤라도 실패 안내로 바꾼다.
  void _gone() {
    _timeout?.cancel();
    if (mounted && _state != _MapState.failed) {
      setState(() => _state = _MapState.failed);
    }
  }

  void _retry() {
    setState(() {
      _attempt++;
      _state = _MapState.loading;
    });
    _startTimer();
  }

  @override
  // 아래 여백은 기본값(홈 표시줄 자리 포함) — 시안 시트에는 없던 [카카오맵에서 보기]가 홈 표시줄에 닿지 않게 한다.
  Widget build(BuildContext context) => SheetBase(
    side: 12,
    children: [
      const SizedBox(height: 12),
      Flexible(
        child: SizedBox(
          height: 710,
          child: Semantics(
            label: '${widget.store.name} 위치 지도',
            container: true,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: ColoredBox(color: AppColors.page, child: _map()),
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      AppButton(mapOpenKakaoText, onTap: () => openKakaoMap(widget.store)),
    ],
  );

  Widget _map() {
    if (!_hasPoint) {
      return _Notice(mapNoCoordinateText, detail: widget.store.address);
    }
    if (_state == _MapState.failed) {
      return _Notice(
        mapFailedText,
        action: SmallButton.line('다시 시도', onTap: _retry),
      );
    }
    final attempt = _attempt;
    return Stack(
      fit: StackFit.expand,
      children: [
        // 실패하면 이 칸이 빠지므로 [다시 시도]는 지도 칸을 새로 만든다.
        storeMapView(
          mapPageOf(widget.store.storeId),
          onReady: () {
            if (attempt == _attempt) _ready();
          },
          onFail: () {
            if (attempt == _attempt) _fail();
          },
          onGone: () {
            if (attempt == _attempt) _gone();
          },
        ),
        if (_state == _MapState.loading)
          const ColoredBox(
            color: AppColors.page,
            child: Center(
              child: CircularProgressIndicator(semanticsLabel: '지도를 불러오는 중'),
            ),
          ),
      ],
    );
  }
}

/// 지도 대신 보이는 안내.
class _Notice extends StatelessWidget {
  const _Notice(this.text, {this.detail, this.action});

  final String text;
  final String? detail;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          Text(text, style: AppText.item, textAlign: TextAlign.center),
          if (detail case final d?)
            KeepWordsText(
              d,
              style: AppText.itemSub,
              textAlign: TextAlign.center,
            ),
          if (action case final a?) ...[const SizedBox(height: 8), a],
        ],
      ),
    ),
  );
}

/// 카카오 지도 페이지를 띄운 웹뷰. 세로 끌기는 시트가 받도록 gestureRecognizers 를 기본(없음)으로 쓴다.
class _KakaoWebMap extends StatefulWidget {
  const _KakaoWebMap(
    this.page, {
    required this.onReady,
    required this.onFail,
    required this.onGone,
  });

  final Uri page;
  final VoidCallback onReady;
  final VoidCallback onFail;
  final VoidCallback onGone;

  @override
  State<_KakaoWebMap> createState() => _KakaoWebMapState();
}

class _KakaoWebMapState extends State<_KakaoWebMap> {
  late final WebViewController _web = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setBackgroundColor(AppColors.page)
    ..enableZoom(false)
    ..addJavaScriptChannel(
      'MapSheet',
      onMessageReceived: (m) {
        if (!mounted) return;
        m.message == 'ready' ? widget.onReady() : widget.onFail();
      },
    )
    ..setNavigationDelegate(
      NavigationDelegate(
        onNavigationRequest: (r) =>
            allowMapNavigation(
              widget.page,
              Uri.parse(r.url),
              mainFrame: r.isMainFrame,
            )
            ? NavigationDecision.navigate
            : NavigationDecision.prevent,
        // 창이 닫히거나 지도 칸이 사라진 뒤 늦게 온 알림은 보지 않는다
        onHttpError: (e) {
          if (mounted && isMapPageError(widget.page, e.request?.uri)) {
            widget.onFail();
          }
        },
        onWebResourceError: (e) {
          if (!mounted) return;
          if (e.errorType == WebResourceErrorType.webContentProcessTerminated) {
            widget.onGone();
          } else if (e.isForMainFrame ?? true) {
            widget.onFail();
          }
        },
      ),
    )
    ..loadRequest(widget.page);

  @override
  Widget build(BuildContext context) => WebViewWidget(controller: _web);
}
