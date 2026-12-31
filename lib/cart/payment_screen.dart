import 'dart:async';

import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../navigation/app_nav.dart';
import '../navigation/screen_frame.dart';
import '../navigation/screens.dart';
import '../widgets/app_theme.dart';
import '../widgets/buttons.dart';
import '../widgets/empty_view.dart';
import '../widgets/app_icon.dart';
import '../widgets/keep_words.dart';
import '../widgets/motion.dart';
import '../widgets/pay_box.dart';
import 'cart_state.dart';
import 'payment_api.dart';
import 'payment_window.dart';

/// 주문완료에 보일 주문 요약(S-OCDONE). 주문을 만들 때의 장바구니에서 정한다.
typedef OrderSummary = ({
  String storeName,
  String firstMenu,
  int count,
  int amount,
});

/// 결제 화면이 받는 값 — 결제 대기 주문 · 결제수단 · 주문 요약.
typedef PaymentArgs = ({int orderId, PayMethod method, OrderSummary summary});

/// 결제 화면을 닫으며 장바구니에 돌려주는 값.
enum PaymentExit {
  /// [다른 수단으로 결제] — 장바구니의 결제수단 영역으로 간다.
  otherMethod,

  /// [주문 취소] — 결제 대기 주문을 버렸다.
  abandoned,
}

/// 승인 결과를 다시 묻는 간격과 횟수 — 2초씩 1분(서버 문서 「앱이 지킬 것」, F-PAYMNT).
const outcomePollEvery = Duration(seconds: 2);
const outcomeWaitFor = Duration(minutes: 1);

/// 승인 직전 확인에서 막힌 까닭. 같은 주문으로는 다시 막히므로 [주문 취소]만 보인다(S-PYFAIL · S-PYAPPR).
const _blockedCodes = {
  'STORE_NOT_ACCEPTING',
  'SOLD_OUT',
  'CUSTOMER_INACTIVE',
  'ORDER_ABANDONED',
  // 승인 뒤 쓸 수 없어 돌려준 결제 — 같은 주문으로 다시 결제해도 같은 결과다.
  'ORDER_NOT_PAYABLE',
  'PAID_ORDER_ABANDONED',
  'ORDER_PAID_BY_ANOTHER',
  'ARRIVAL_PASSED',
};

enum _Step { starting, window, checking, failed, unknown, closed }

/// 결제(F-PAYMNT · S-PYAPPR · S-PYFAIL · NAV-08) — 결제창 → 「결제를 확인하고 있습니다.」 → 주문완료 · 결제 실패 · 결과를 모름.
/// 결제창과 확인 중에는 뒤로가기를 막는다. 결제 실패의 뒤로가기는 장바구니다.
class PaymentScreen extends StatefulWidget {
  const PaymentScreen(this.args, {super.key});

  final PaymentArgs args;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  _Step _step = _Step.starting;
  Map<String, String>? _fields;
  String? _failCode;
  String? _failMessage;
  bool _busy = false;

  /// 결제창을 연 적이 있는지. 그 뒤의 결과 조회 404 는 아직 기록이 보이지 않는 것일 수 있어 다시 묻는다.
  bool _windowOpened = false;

  /// 시도마다 올린다. 앞 시도의 늦은 답은 쓰지 않는다.
  int _attempt = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  /// 결제창을 연다. 처음 · [다시 시도](같은 결제수단, S-PYFAIL)가 부른다.
  Future<void> _start() async {
    final attempt = ++_attempt;
    setState(() => _step = _Step.starting);
    try {
      final fields = await PaymentApi.start(
        widget.args.orderId,
        widget.args.method,
      );
      if (!mounted || attempt != _attempt) return;
      setState(() {
        _fields = fields;
        _step = _Step.window;
        _windowOpened = true;
      });
    } on ApiException catch (e) {
      if (!mounted || attempt != _attempt) return;
      // 409 면 결과를 모르는 결제가 있거나 이미 끝난 주문이다 — 결과를 다시 묻고 그 상태대로 안내한다(서버 문서).
      if (e.status == 409) return _check(attempt);
      _fail(e.code, e.message);
    }
  }

  /// 결제창이 인증 결과 화면까지 불러왔다.
  void _returned() {
    if (_step != _Step.window) return;
    unawaited(_check(_attempt));
  }

  /// 「결제를 확인하고 있습니다.」 — 2초마다 1분까지 묻는다.
  /// 횟수가 아니라 시간으로 끝낸다 — 응답이 느려도(한 번에 15초까지) 1분이 지나면 멈춘다.
  Future<void> _check(int attempt) async {
    setState(() => _step = _Step.checking);
    final over = Completer<void>();
    final deadline = Timer(outcomeWaitFor, over.complete);
    try {
      while (!over.isCompleted) {
        if (await _askOnce(attempt, over.future) case final done? when done) {
          return;
        }
        if (!mounted || attempt != _attempt) return;
        await Future.any([Future<void>.delayed(outcomePollEvery), over.future]);
        if (!mounted || attempt != _attempt) return;
      }
    } finally {
      deadline.cancel();
    }
    // 승인됐을 수 있어 다시 결제하게 하지 않는다(F-PAYMNT).
    if (mounted && attempt == _attempt) setState(() => _step = _Step.unknown);
  }

  /// 한 번 묻는다. 끝났으면(주문완료 · 실패로 옮김 · 접속 끝) true, 다시 물어야 하면 false, 기한이 지났으면 null.
  Future<bool?> _askOnce(int attempt, Future<void> over) async {
    try {
      final o = await Future.any<PaymentOutcome?>([
        PaymentApi.outcome(widget.args.orderId),
        over.then((_) => null),
      ]);
      if (o == null) return null;
      if (!mounted || attempt != _attempt) return true;
      if (o.paid case final paid?) {
        _done(paid);
        return true;
      }
      if (o.isFailed) {
        // 같은 주문이 다른 결제로 이미 결제됐다 — 실패가 아니니 주문내역에서 보게 한다.
        if (o.code == 'ORDER_ALREADY_PAID') {
          setState(() => _step = _Step.unknown);
        } else {
          _fail(o.code, o.message);
        }
        return true;
      }
      return false;
    } on ApiException catch (e) {
      if (!mounted || attempt != _attempt) return true;
      // 결제창을 열지 못했는데 결제 기록이 없으면(다른 기기가 주문을 버림) 결제한 적이 없으니 실패로 알린다.
      // 결제창을 연 뒤면 앞단이 잠깐 준 404 일 수 있어 다시 묻는다.
      if (e.status == 404 && !_windowOpened) {
        _fail(e.code, e.message);
        return true;
      }
      // 접속이 끝났으면 회원 쪽이 홈으로 옮기고 알린다.
      if (e.status == 401) return true;
      // 끊겼으면 다음 차례에 다시 묻는다.
      return false;
    }
  }

  void _done(PaidOrder paid) {
    // 장바구니는 서버가 승인하며 비웠다. 앱 표시만 맞춘다(S-OCDONE).
    cart.paid();
    appNav.reset(
      AppScreen.orderDone,
      args: (paid: paid, summary: widget.args.summary),
    );
  }

  void _fail(String? code, String? message) {
    if (!mounted) return;
    setState(() {
      _step = _Step.failed;
      _failCode = code;
      _failMessage = message;
    });
  }

  /// 결제창 [닫기] — 한 번 묻고, 끝나지 않았으면 「결제를 마치지 않았습니다」를 보인다. 인증이 늦게 끝날 수 있어
  /// 새 주문으로 이어지는 [다른 수단으로 결제]는 두지 않는다(같은 주문의 [다시 시도]는 서버가 두 번 승인하지 않는다).
  Future<void> _closeWindow() async {
    final attempt = ++_attempt;
    setState(() => _step = _Step.checking);
    try {
      final o = await PaymentApi.outcome(widget.args.orderId);
      if (!mounted || attempt != _attempt) return;
      if (o.paid case final paid?) return _done(paid);
      // 같은 주문이 다른 결제로 이미 결제됐다 — 실패가 아니다.
      if (o.isFailed && o.code == 'ORDER_ALREADY_PAID') {
        return setState(() => _step = _Step.unknown);
      }
      if (o.isFailed) return _fail(o.code, o.message);
    } on ApiException {
      // 묻지 못해도 닫은 화면으로 간다. [다시 시도]가 결과를 다시 묻는다.
    }
    if (mounted && attempt == _attempt) setState(() => _step = _Step.closed);
  }

  /// 장바구니로 돌아간다 — [주문 취소] · [다른 수단으로 결제] · 뒤로가기. 먼저 결제 대기 주문을 버리고, 버렸을 때만 간다.
  /// 앞 결제가 그사이 승인됐을 수 있어서다 — 버리지 않고 가면 옛 장바구니로 새 주문을 만들어 두 번 결제될 수 있다.
  /// 이미 결제된 주문이면(409 `ORDER_ALREADY_PAID`) 결과를 다시 물어 주문완료로 보낸다.
  Future<void> _leave(PaymentExit exit) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await PaymentApi.abandon(widget.args.orderId);
      if (mounted) appNav.close(exit);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.status == 409 && e.code == 'ORDER_ALREADY_PAID') {
        setState(() => _busy = false);
        return _check(++_attempt);
      }
      await appNav.alert(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // 결제창 · 결제창을 여는 중 · 결과를 묻는 중에만 뒤로가기를 막는다.
    final waiting =
        _step == _Step.starting ||
        _step == _Step.window ||
        _step == _Step.checking;
    return ScreenFrame(
      screen: AppScreen.payment,
      title: switch (_step) {
        _Step.failed => '결제 실패',
        _ => '결제',
      },
      background: Colors.white,
      busy: _busy,
      // 결제 응답을 기다리는 동안 뒤로가기를 막는다(NAV-08). 실패면 장바구니로, 결과를 모르면 홈으로.
      holdBack: waiting,
      busyMessage: waiting ? '결제를 처리하고 있습니다.' : null,
      // 결제창이 오류 화면 등에 멈춰도 나갈 수 있게 머리줄에 [닫기]를 둔다.
      action: _step == _Step.window
          ? Tappable(
              onTap: _closeWindow,
              label: '결제창 닫기',
              child: const SizedBox.square(
                dimension: 44,
                child: Center(child: AppIcon('close', size: 32)),
              ),
            )
          : null,
      onBack: switch (_step) {
        _Step.failed || _Step.closed => () => _leave(PaymentExit.abandoned),
        _Step.unknown => () => appNav.goTab(AppScreen.home),
        _ => null,
      },
      child: switch (_step) {
        _Step.window => paymentWindow(
          _fields!,
          onReturned: _returned,
          onFailed: (message) => _fail(null, message),
        ),
        _Step.starting ||
        _Step.checking => _Checking(checking: _step == _Step.checking),
        _Step.failed => _failed(),
        _Step.unknown => _unknown(),
        _Step.closed => _closed(),
      },
    );
  }

  Widget _failed() {
    final blocked = _blockedCodes.contains(_failCode);
    return _Centered(
      children: [
        EmptyView(
          icon: 'pay_failed',
          circle: AppColors.failed,
          title: '결제에 실패했습니다',
          // PG 가 준 실패 사유를 그대로 보인다(F-PAYMNT).
          message: _failMessage ?? ApiClient.failMessage,
        ),
        const SizedBox(height: 48),
        if (!blocked) ...[
          AppButton.look('다시 시도', ButtonLook.pay, onTap: _start),
          const SizedBox(height: 8),
          AppButton.look(
            '다른 수단으로 결제',
            ButtonLook.active,
            onTap: () => _leave(PaymentExit.otherMethod),
          ),
          const SizedBox(height: 8),
        ],
        AppButton.look(
          '주문 취소',
          ButtonLook.line,
          onTap: () => _leave(PaymentExit.abandoned),
        ),
      ],
    );
  }

  Widget _closed() => _Centered(
    children: [
      const EmptyView(
        icon: 'pay_failed',
        circle: AppColors.failed,
        title: '결제를 마치지 않았습니다',
        message: '결제창을 닫았습니다. 결제를 끝냈다면 주문내역에서 확인할 수 있습니다.',
      ),
      const SizedBox(height: 48),
      AppButton.look('다시 시도', ButtonLook.pay, onTap: _start),
      const SizedBox(height: 8),
      AppButton.look(
        '주문 취소',
        ButtonLook.line,
        onTap: () => _leave(PaymentExit.abandoned),
      ),
    ],
  );

  Widget _unknown() => _Centered(
    children: [
      const EmptyView(
        icon: 'pay_failed',
        title: '결제 결과를 아직 확인하지 못했습니다.',
        message: '주문내역에서 확인할 수 있습니다.',
      ),
      const SizedBox(height: 48),
      // 주문내역이 생기기 전까지 여기서 다시 물을 수 있게 한다. 다시 결제하는 버튼은 두지 않는다.
      AppButton.look(
        '다시 확인',
        ButtonLook.active,
        onTap: () => _check(++_attempt),
      ),
      const SizedBox(height: 8),
      AppButton.look(
        '주문내역',
        ButtonLook.line,
        onTap: () => appNav.goTab(AppScreen.orders),
      ),
      const SizedBox(height: 8),
      AppButton.look(
        '홈으로',
        ButtonLook.line,
        onTap: () => appNav.goTab(AppScreen.home),
      ),
    ],
  );
}

/// 결제창을 여는 중 · 승인 결과를 기다리는 중.
class _Checking extends StatelessWidget {
  const _Checking({required this.checking});

  final bool checking;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [
        const CircularProgressIndicator(color: AppColors.primary),
        if (checking)
          const KeepWordsText('결제를 확인하고 있습니다.', style: AppText.item),
      ],
    ),
  );
}

/// 가운데에 놓는 안내 · 버튼 묶음. 화면이 낮거나 글자가 크면 스크롤한다.
class _Centered extends StatelessWidget {
  const _Centered({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    slivers: [
      SliverFillRemaining(
        hasScrollBody: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpace.edge,
            24,
            AppSpace.edge,
            24 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 290),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
