import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart' show LocationPermission;
import 'package:pickup/home/home_location.dart';
import 'package:pickup/home/home_tab.dart';
import 'package:pickup/home/location.dart';
import 'package:pickup/home/location_consent.dart';
import 'package:pickup/home/location_sheet.dart';
import 'package:pickup/main.dart';
import 'package:pickup/member/demo_member_api.dart';
import 'package:pickup/member/member_api.dart';
import 'package:pickup/member/member_scope.dart';
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/navigation/screens.dart';
import 'package:pickup/search/search_screen.dart';
import 'package:pickup/widgets/top_nav.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_location.dart';

const _leaveAsk = '입력한 내용이 저장되지 않습니다. 나가시겠습니까?';

late TestLocation location;

class TestLocation extends FakeLocation {
  TestLocation() : super(current: LocationPermission.whileInUse);

  @override
  Future<LocationPermission> request() async {
    requests++;
    await Future<void>.delayed(const Duration(milliseconds: 100));
    // Android 는 deniedForever 를 요청의 답으로만 준다.
    current =
        defaultTargetPlatform == TargetPlatform.android &&
            afterRequest == LocationPermission.deniedForever
        ? LocationPermission.denied
        : afterRequest;
    return afterRequest;
  }
}

/// [gate] 를 끝낼 때까지 응답하지 않는다.
class SlowApi extends DemoMemberApi {
  Completer<void> gate = Completer<void>();

  @override
  Future<Member> login(String email, String password, {required bool keep}) =>
      gate.future.then((_) => super.login(email, password, keep: keep));

  @override
  Future<void> verifyResetCode(String email, String code) =>
      gate.future.then((_) => super.verifyResetCode(email, code));

  @override
  Future<String> findEmail({required String name, required String phone}) =>
      gate.future.then((_) => super.findEmail(name: name, phone: phone));

  @override
  Future<Terms> terms(TermsType type) => slowTerms
      ? gate.future.then((_) => super.terms(type))
      : type == TermsType.marketing
      ? super
            .terms(type)
            .then(
              (t) => Terms(type: type, version: marketingVersion, body: t.body),
            )
      : super.terms(type);

  bool slowTerms = false;

  /// 서버의 마케팅 약관이 바뀐 상태.
  String marketingVersion = '예시';
  final saved = <String?>[];

  @override
  Future<DateTime> saveConsent(
    Consent consent,
    bool agreed, {
    String? termsVersion,
  }) async {
    if (agreed && marketingVersion != termsVersion) {
      throw MemberError.termsChanged;
    }
    saved.add(termsVersion);
    return super.saveConsent(consent, agreed);
  }

  @override
  Future<Member> signUp(SignUpInput input) {
    final version = input.termsVersions[TermsType.marketing];
    if (version != marketingVersion) throw MemberError.termsChanged;
    return super.signUp(
      SignUpInput(
        email: input.email,
        password: input.password,
        name: input.name,
        phone: input.phone,
        termsVersions: const {},
        marketingPush: input.marketingPush,
        marketingSms: input.marketingSms,
      ),
    );
  }

  /// 서버가 접속을 끝낸 상태.
  bool ended = false;

  @override
  Future<Map<Consent, bool>> consents() async {
    if (!ended) return super.consents();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    onSignedOut?.call();
    throw MemberError.signedOut;
  }
}

/// 실패하거나 답을 미루고, 부른 횟수를 센다.
class FlakyApi extends DemoMemberApi {
  bool fail = false;
  bool failLocation = false;
  bool expired = false;

  @override
  Future<({bool agreed, DateTime? changedAt, String? version})>
  locationConsent() {
    if (failLocation) throw MemberError.network;
    return super.locationConsent();
  }

  Completer<void>? loading;
  Completer<void>? termsGate;
  TermsType? failTerms;
  Completer<void>? failGate;
  Completer<void>? signUpGate;
  int signUps = 0;
  int withdrawals = 0;

  @override
  Future<Map<Consent, bool>> consents() async {
    await loading?.future;
    return super.consents();
  }

  @override
  Future<DateTime> saveConsent(
    Consent consent,
    bool agreed, {
    String? termsVersion,
  }) {
    if (expired) {
      onSignedOut?.call();
      throw MemberError.signedOut;
    }
    if (fail) throw MemberError.network;
    return super.saveConsent(consent, agreed, termsVersion: termsVersion);
  }

  @override
  Future<Terms> terms(TermsType type) async {
    await termsGate?.future;
    if (type == failTerms) {
      await failGate?.future;
      throw MemberError.network;
    }
    return super.terms(type);
  }

  @override
  Future<Member> signUp(SignUpInput input) async {
    signUps++;
    await signUpGate?.future;
    return super.signUp(input);
  }

  @override
  Future<void> withdraw({
    required Set<WithdrawReason> reasons,
    required String comment,
  }) {
    withdrawals++;
    return super.withdraw(reasons: reasons, comment: comment);
  }
}

late DemoMemberApi api;
late MemberSession session;

Future<void> start(
  WidgetTester tester, {
  bool member = false,
  DemoMemberApi? use,
}) async {
  tester.view.physicalSize = const Size(375, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  api = use ?? DemoMemberApi();
  session = MemberSession(api);
  if (member) {
    session.value = await api.login(
      DemoMemberApi.demoEmail,
      DemoMemberApi.demoPassword,
      keep: true,
    );
  }
  deviceLocation = location = TestLocation();
  await tester.pumpWidget(PickupApp(key: UniqueKey(), session: session));
  await tester.pumpAndSettle();
}

Finder field(String label) => find.descendant(
  of: find.byWidgetPredicate(
    (w) => w is Semantics && w.properties.label == label,
  ),
  matching: find.byType(TextField),
);

Finder button(String text) => find.widgetWithText(TextButton, text);

bool enabled(WidgetTester t, String text) =>
    t.widget<TextButton>(button(text)).onPressed != null;

Future<void> tap(WidgetTester t, Finder f) async {
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> type(WidgetTester t, String label, String value) async {
  await t.enterText(field(label), value);
  await t.pumpAndSettle();
}

/// 안내(2초)가 사라질 때까지 기다린다 — 타이머가 남으면 시험이 실패한다.
Future<void> toastGone(WidgetTester t) => t.pump(const Duration(seconds: 3));

Future<void> systemBack(WidgetTester t) async {
  await t.binding.handlePopRoute();
  await t.pumpAndSettle();
}

/// 맨 위 머리줄의 제목. 홈은 로고만 보이고 제목은 「홈」이다. 사진 위에서는 숨긴다.
String title(WidgetTester t) {
  final nav = t.widget<TopNav>(find.byType(TopNav).last);
  return nav.onPhoto ? '' : nav.title;
}

Future<void> login(WidgetTester t, {String? password}) async {
  await type(t, '이메일', DemoMemberApi.demoEmail);
  await type(t, '비밀번호', password ?? DemoMemberApi.demoPassword);
  await tap(t, button('로그인'));
}

void main() {
  group('로그인', () {
    testWidgets('비회원은 로그인 화면으로 시작하고 ← 를 누르면 홈을 둘러본다', (t) async {
      await start(t);
      expect(title(t), '로그인');
      await tap(t, find.bySemanticsLabel('뒤로가기'));
      expect(title(t), '홈');
      await tap(t, find.text('찜'));
      expect(title(t), '로그인');
      await tap(t, find.bySemanticsLabel('뒤로가기'));
      expect(title(t), '홈');
    });

    testWidgets('첫 로그인 화면에서 기기 뒤로가기나 밀기로 홈에 간다', (t) async {
      await start(t);
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await t.flingFrom(const Offset(5, 400), const Offset(200, 0), 800);
        await t.pumpAndSettle();
      } else {
        await systemBack(t);
      }
      expect(title(t), '홈');
      expect(find.bySemanticsLabel('뒤로가기'), findsNothing);
    }, variant: TargetPlatformVariant.mobile());

    testWidgets('비회원은 회원가입 화면에서 약관을 본다', (t) async {
      await start(t);
      expect(find.text('약관 및 정책'), findsNothing);
      await tap(t, button('회원가입'));
      await t.ensureVisible(button('개인정보처리방침'));
      await tap(t, button('개인정보처리방침'));
      expect(button('닫기'), findsOneWidget);
    });

    testWidgets('로그인이 유효하면 홈으로 시작한다', (t) async {
      await start(t, member: true);
      expect(title(t), '홈');
    });

    testWidgets('틀리면 이유를 나누지 않고 알리고, 맞으면 홈으로 간다', (t) async {
      await start(t);
      await login(t, password: 'wrong');
      expect(find.text('이메일 또는 비밀번호가 일치하지 않습니다.'), findsOneWidget);
      await login(t);
      expect(title(t), '홈');
    });

    testWidgets('빈 칸에서 키보드 완료를 눌러도 실패로 세지 않는다', (t) async {
      await start(t);
      for (var i = 0; i < 5; i++) {
        await t.showKeyboard(field('비밀번호'));
        await t.testTextInput.receiveAction(TextInputAction.done);
        await t.pumpAndSettle();
      }
      await login(t);
      expect(title(t), '홈');
    });

    testWidgets('응답을 기다리는 동안 다른 화면을 열거나 나갈 수 없다', (t) async {
      final slow = SlowApi();
      await start(t, use: slow);
      await login(t);
      await t.tap(button('회원가입'), warnIfMissed: false);
      await t.pumpAndSettle();
      await systemBack(t);
      expect(title(t), '로그인');
      slow.gate.complete();
      await t.pumpAndSettle();
      expect(title(t), '홈');
    });

    testWidgets('회원 탭을 연달아 눌러도 로그인 화면은 하나만 열린다', (t) async {
      await start(t);
      await tap(t, find.bySemanticsLabel('뒤로가기'));
      await t.tap(find.text('찜'));
      await t.tap(find.text('찜'));
      await t.pumpAndSettle();
      await login(t);
      expect(title(t), '즐겨찾기');
    });

    testWidgets('비회원이 누른 탭으로 로그인한 뒤 돌아간다', (t) async {
      await start(t);
      await tap(t, find.bySemanticsLabel('뒤로가기'));
      await tap(t, find.text('마이페이지'));
      expect(title(t), '로그인');
      await systemBack(t);
      expect(title(t), '홈');
      await tap(t, find.text('마이페이지'));
      await login(t);
      expect(title(t), '마이페이지');
      expect(find.text('김지영님'), findsOneWidget);
      expect(find.text('010-****-2560'), findsOneWidget);
    });
  });

  group('회원가입', () {
    Future<void> fill(WidgetTester t, {bool verify = true}) async {
      await tap(t, button('회원가입'));
      await type(t, '이메일', 'new@whale.test');
      await tap(t, button('중복확인'));
      await type(t, '비밀번호', 'abcd123!');
      await type(t, '비밀번호 확인', 'abcd123!');
      await type(t, '이름', '홍길동');
      await type(t, '휴대폰번호', '010-1234-5678');
      if (!verify) return;
      await tap(t, button('인증번호 받기'));
      await type(t, '인증번호', '1234');
      await tap(t, button('확인'));
    }

    for (final fromHome in [false, true]) {
      final from = fromHome ? '홈에서 연' : '첫';
      testWidgets('$from 로그인 화면에서 가입하면 회원으로 홈에 간다', (t) async {
        await start(t);
        if (fromHome) {
          await tap(t, find.bySemanticsLabel('뒤로가기'));
          await tap(t, find.text('찜'));
        }
        await fill(t);
        await tap(t, find.text('전체 동의'));
        await tap(t, button('회원가입'));
        await t.tap(button('홈 화면으로 이동'));
        await t.pump();
        await t.pump(const Duration(milliseconds: 100));
        // 첫 로그인 화면은 홈으로 바뀌는 동안 비치지 않아야 한다.
        if (!fromHome) expect(find.text('자동로그인'), findsNothing);
        await t.pumpAndSettle();
        expect(title(t), '홈');
        expect(session.value, isNotNull);
      });
    }

    testWidgets('인증번호를 확인해야 가입할 수 있다', (t) async {
      await start(t);
      await fill(t, verify: false);
      await tap(t, find.text('전체 동의'));
      expect(t.widget<TextField>(field('인증번호')).enabled, isFalse);
      expect(find.text('1234'), findsNothing);

      await tap(t, button('인증번호 받기'));
      expect(find.text('1234'), findsOneWidget);
      await type(t, '인증번호', '123');
      expect(enabled(t, '확인'), isFalse);

      const wrong = '인증번호가 일치하지 않습니다.';
      await type(t, '인증번호', '0000');
      await tap(t, button('확인'));
      expect(find.text(wrong), findsOneWidget);
      // 다른 칸을 고쳐도 틀린 번호가 그대로면 이유가 남는다.
      await type(t, '이름', '김지영');
      expect(find.text(wrong), findsOneWidget);

      await tap(t, button('인증번호 다시 받기'));
      expect(find.text(wrong), findsNothing);
      expect(t.widget<TextField>(field('인증번호')).controller!.text, isEmpty);
      await type(t, '인증번호', '1234');
      expect(enabled(t, '회원가입'), isFalse);
      await tap(t, button('확인'));
      expect(find.text('휴대폰 인증이 완료되었습니다.'), findsOneWidget);
      expect(enabled(t, '인증 완료'), isFalse);
      expect(enabled(t, '회원가입'), isTrue);
    });

    testWidgets('인증한 뒤 휴대폰번호를 고치면 되돌려도 다시 인증한다', (t) async {
      await start(t);
      await fill(t);
      await tap(t, find.text('전체 동의'));
      expect(enabled(t, '회원가입'), isTrue);
      await type(t, '휴대폰번호', '01099998888');
      expect(t.widget<TextField>(field('인증번호')).controller!.text, isEmpty);
      await type(t, '휴대폰번호', '01012345678');
      expect(enabled(t, '회원가입'), isFalse);
      expect(enabled(t, '인증번호 받기'), isTrue);
    });

    testWidgets('이메일을 고치면 인증번호 안내를 감추고, 다시 확인하면 이어서 인증한다', (t) async {
      await start(t);
      await fill(t, verify: false);
      await tap(t, button('인증번호 받기'));
      await type(t, '이메일', 'other@whale.test');
      expect(find.text('1234'), findsNothing);
      await tap(t, button('중복확인'));
      expect(find.text('1234'), findsOneWidget);
    });

    testWidgets('좁은 화면에서 글자를 크게 해도 인증번호 안내가 넘치지 않는다', (t) async {
      await start(t);
      await fill(t, verify: false);
      await tap(t, button('인증번호 받기'));
      t.view.physicalSize = Size(320 * t.view.devicePixelRatio, 9000);
      t.platformDispatcher.textScaleFactorTestValue = 3;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.pumpAndSettle();
      expect(
        t.getTopLeft(find.text('1234')).dy,
        greaterThan(t.getTopLeft(field('휴대폰번호')).dy),
      );
      expect(t.getTopRight(find.text('1234')).dx, lessThan(320));
    });

    testWidgets('중복확인은 이메일 형식이 맞을 때 켜지고 색이 달라진다', (t) async {
      Color? color() => t
          .widget<Material>(
            find.descendant(
              of: button('중복확인'),
              matching: find.byType(Material),
            ),
          )
          .color;
      await start(t);
      await tap(t, button('회원가입'));
      await type(t, '이메일', 'new@whale');
      expect(enabled(t, '중복확인'), isFalse);
      final off = color();
      await type(t, '이메일', 'new@whale.test');
      expect(enabled(t, '중복확인'), isTrue);
      expect(color(), isNot(off));
      await tap(t, button('중복확인'));
      expect(enabled(t, '중복확인'), isFalse);
    });

    testWidgets('규칙에 맞지 않으면 칸 아래에 이유를 보이고, 고치면 사라진다', (t) async {
      const password = '영문, 숫자, 특수문자를 모두 포함해 8~20자로 입력하세요.';
      const confirm = '비밀번호가 일치하지 않습니다.';
      const phone = '휴대폰번호를 정확히 입력하세요.';
      await start(t);
      await fill(t);
      for (final text in [password, confirm, phone]) {
        expect(find.text(text), findsNothing);
      }
      await type(t, '비밀번호', 'abcd1234');
      await type(t, '휴대폰번호', '0101234');
      for (final text in [password, confirm, phone]) {
        expect(find.text(text), findsOneWidget);
      }
      await type(t, '비밀번호', 'abcd123!');
      await type(t, '휴대폰번호', '01012345678');
      for (final text in [password, confirm, phone]) {
        expect(find.text(text), findsNothing);
      }
    });

    testWidgets('이미 가입한 이메일이면 다음 칸이 켜지지 않는다', (t) async {
      await start(t);
      await tap(t, button('회원가입'));
      await type(t, '이메일', DemoMemberApi.demoEmail);
      await tap(t, button('중복확인'));
      expect(find.text('이미 사용 중인 이메일입니다.'), findsOneWidget);
      expect(t.widget<TextField>(field('비밀번호')).enabled, isFalse);
    });

    testWidgets('필수 동의를 모두 해야 가입되고, 가입하면 로그인된다', (t) async {
      await start(t);
      await fill(t);
      expect(enabled(t, '회원가입'), isFalse);
      for (final text in ['서비스 이용약관', '개인정보 수집·이용', '개인정보 제3자 제공']) {
        await tap(t, find.textContaining(text));
      }
      expect(enabled(t, '회원가입'), isFalse);
      await tap(t, find.textContaining('만 14세 이상입니다.'));
      expect(enabled(t, '회원가입'), isTrue);

      await tap(t, button('회원가입'));
      expect(find.text('회원가입이 완료되었습니다'), findsOneWidget);
      expect(find.text('010-1234-5678'), findsOneWidget);
      expect(session.value?.email, 'new@whale.test');
      expect(await api.consents(), {for (final c in Consent.values) c: false});

      await systemBack(t);
      expect(title(t), '홈');
    });

    testWidgets('약관을 모두 받기 전에는 동의할 수 없다', (t) async {
      final slow = SlowApi()..slowTerms = true;
      await start(t, use: slow);
      await tap(t, button('회원가입'));
      Checkbox all() => t.widget<Checkbox>(find.byType(Checkbox).first);
      expect(all().onChanged, isNull);
      slow.gate.complete();
      await t.pumpAndSettle();
      expect(all().onChanged, isNotNull);
    });

    testWidgets('가입하는 동안 약관이 바뀌면 가입되지 않고 새 약관에 다시 동의한다', (t) async {
      final slow = SlowApi()..gate.complete();
      await start(t, use: slow);
      await fill(t);
      await tap(t, find.text('전체 동의'));
      slow.marketingVersion = 'v2';
      await tap(t, button('회원가입'));
      expect(find.text(MemberError.termsChanged.message), findsOneWidget);
      expect(session.value, isNull);
      expect(enabled(t, '회원가입'), isFalse);

      await tap(t, find.text('전체 동의'));
      await tap(t, button('회원가입'));
      expect(find.text('회원가입이 완료되었습니다'), findsOneWidget);
      expect(session.value?.email, 'new@whale.test');
    });

    testWidgets('중복확인 뒤 이메일을 고치면 다시 확인해야 한다', (t) async {
      await start(t);
      await fill(t);
      await tap(t, find.text('전체 동의'));
      expect(enabled(t, '회원가입'), isTrue);
      await type(t, '이메일', 'other@whale.test');
      expect(enabled(t, '회원가입'), isFalse);
      await type(t, '이메일', 'new@whale.test');
      expect(enabled(t, '회원가입'), isFalse);
    });

    testWidgets('입력한 값이 있으면 나가기 전에 확인한다', (t) async {
      await start(t);
      await tap(t, button('회원가입'));
      await type(t, '이메일', 'a');
      await systemBack(t);
      expect(find.text(_leaveAsk), findsOneWidget);
      await tap(t, button('계속 입력'));
      expect(title(t), '회원가입');
      await tap(t, find.bySemanticsLabel('뒤로가기'));
      await tap(t, button('나가기'));
      expect(title(t), '로그인');
    });
  });

  testWidgets('입력 중에 iOS 에서 왼쪽 끝을 밀어도 나가기 전에 확인한다', (t) async {
    await start(t);
    await tap(t, button('회원가입'));
    await type(t, '이메일', 'a');
    await t.dragFrom(const Offset(5, 900), const Offset(200, 0));
    await t.pumpAndSettle();
    expect(find.text(_leaveAsk), findsOneWidget);
    await tap(t, button('계속 입력'));
    // 밀다가 되돌리면 묻지 않는다.
    final g = await t.startGesture(const Offset(5, 900));
    await g.moveBy(const Offset(200, 0));
    await g.moveBy(
      const Offset(-60, 0),
      timeStamp: const Duration(milliseconds: 40),
    );
    await g.moveBy(
      const Offset(-40, 0),
      timeStamp: const Duration(milliseconds: 80),
    );
    await g.up(timeStamp: const Duration(milliseconds: 81));
    await t.pumpAndSettle();
    expect(find.text(_leaveAsk), findsNothing);
    await t.dragFrom(const Offset(5, 900), const Offset(200, 0));
    await t.pumpAndSettle();
    await tap(t, button('나가기'));
    expect(title(t), '로그인');
    // 입력한 값이 없으면 기본 동작으로 바로 나간다.
    await tap(t, button('회원가입'));
    await t.dragFrom(const Offset(5, 900), const Offset(300, 0));
    await t.pumpAndSettle();
    expect(title(t), '로그인');
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  for (final member in [true, false]) {
    final from = member ? '다른 탭' : '로그인 화면';
    testWidgets('$from에 다녀오면 종료 안내부터 다시 보인다(NAV-14)', (t) async {
      final calls = <String>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          calls.add(call.method);
          return null;
        },
      );
      addTearDown(
        () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await start(t, member: member);
      if (!member) await tap(t, find.bySemanticsLabel('뒤로가기'));
      await systemBack(t);
      await tap(t, find.text('찜'));
      await systemBack(t);
      await systemBack(t);
      expect(calls, isNot(contains('SystemNavigator.pop')));
      await systemBack(t);
      expect(calls, contains('SystemNavigator.pop'));
      await toastGone(t);
    });
  }

  group('아이디 / 비밀번호 찾기', () {
    testWidgets('이메일을 고치면 새 비밀번호를 다시 입력하고, 되돌리면 받은 번호를 쓴다', (t) async {
      await start(t);
      await tap(t, button('비밀번호 찾기'));
      await type(t, '이메일', DemoMemberApi.demoEmail);
      await tap(t, button('인증번호 발송'));
      await type(t, '인증번호', DemoMemberApi.demoCode);
      await tap(t, button('확인'));
      await type(t, '새 비밀번호', 'next123!');
      await type(t, '이메일', 'other@whale.test');
      expect(t.widget<TextField>(field('새 비밀번호')).controller!.text, isEmpty);
      expect(t.widget<TextField>(field('인증번호')).enabled, isFalse);
      await type(t, '이메일', DemoMemberApi.demoEmail);
      expect(t.widget<TextField>(field('인증번호')).enabled, isTrue);
      await tap(t, button('확인'));
      expect(button('인증 완료'), findsOneWidget);
    });

    testWidgets('첫 글자를 입력해도 입력값과 키보드가 유지된다', (t) async {
      await start(t);
      await tap(t, button('비밀번호 찾기'));
      await type(t, '이메일', 'a');
      final email = t.widget<TextField>(field('이메일'));
      expect(email.controller!.text, 'a');
      expect(t.testTextInput.isVisible, isTrue);
    }, variant: TargetPlatformVariant.mobile());

    testWidgets('비밀번호 찾기에 입력한 값이 있으면 탭을 바꾸거나 나갈 때 확인한다', (t) async {
      await start(t);
      await tap(t, button('비밀번호 찾기'));
      await type(t, '이메일', 'a');
      await tap(t, button('아이디 찾기').last);
      expect(find.text(_leaveAsk), findsOneWidget);
      await tap(t, button('계속 입력'));
      expect(field('새 비밀번호'), findsOneWidget);
      await tap(t, find.bySemanticsLabel('뒤로가기'));
      await tap(t, button('나가기'));
      expect(title(t), '로그인');
    });

    testWidgets('아이디를 찾는 동안 나갈 수 없고, 고친 입력에는 결과를 보이지 않는다', (t) async {
      final slow = SlowApi();
      await start(t, use: slow);
      await tap(t, button('아이디 찾기'));
      await type(t, '이름', '김지영');
      await type(t, '휴대폰번호', '01012342560');
      await tap(t, button('아이디 찾기').last);
      await systemBack(t);
      expect(title(t), '아이디 / 비밀번호 찾기');
      await type(t, '이름', '홍길동');
      slow.gate.complete();
      await t.pumpAndSettle();
      expect(find.text('de***@whale.test'), findsNothing);
      await systemBack(t);
      expect(title(t), '로그인');
    });

    testWidgets('확인을 기다리는 동안 이메일을 고치면 인증되지 않는다', (t) async {
      final slow = SlowApi();
      await start(t, use: slow);
      await tap(t, button('비밀번호 찾기'));
      await type(t, '이메일', DemoMemberApi.demoEmail);
      await tap(t, button('인증번호 발송'));
      await type(t, '인증번호', DemoMemberApi.demoCode);
      await tap(t, button('확인'));
      await type(t, '이메일', 'other@whale.test');
      slow.gate.complete();
      await t.pumpAndSettle();
      expect(t.widget<TextField>(field('새 비밀번호')).enabled, isFalse);
    });

    testWidgets('인증번호를 5회 틀리면 다시 발송해야 한다', (t) async {
      await start(t);
      await tap(t, button('비밀번호 찾기'));
      await type(t, '이메일', DemoMemberApi.demoEmail);
      await tap(t, button('인증번호 발송'));
      await type(t, '인증번호', '000000');
      for (var i = 0; i < 5; i++) {
        await tap(t, button('확인'));
      }
      expect(find.text(MemberError.codeLocked.message), findsOneWidget);
      // 1분 안이라 재발송이 거절돼도 못 쓰는 이유는 그대로 보인다.
      await tap(t, button('인증번호 재발송'));
      expect(find.text(MemberError.codeTooSoon.message), findsOneWidget);
      expect(find.text(MemberError.codeLocked.message), findsOneWidget);
      expect(enabled(t, '확인'), isFalse);
    });

    testWidgets('이름과 휴대폰번호가 맞으면 가린 이메일을 보인다', (t) async {
      await start(t);
      await tap(t, button('아이디 찾기'));
      await type(t, '이름', '김지영');
      await type(t, '휴대폰번호', '01000000000');
      await tap(t, button('아이디 찾기').last);
      expect(find.text('일치하는 회원정보가 없습니다.'), findsOneWidget);
      await type(t, '휴대폰번호', '01012342560');
      expect(find.text('일치하는 회원정보가 없습니다.'), findsNothing);
      await tap(t, button('아이디 찾기').last);
      expect(find.text('de***@whale.test'), findsOneWidget);
    });

    testWidgets('인증한 뒤 비밀번호를 바꾸고 로그인된 채 홈으로 간다', (t) async {
      await start(t);
      await tap(t, button('비밀번호 찾기'));
      await type(t, '이메일', DemoMemberApi.demoEmail);
      await tap(t, button('인증번호 발송'));
      await type(t, '인증번호', '000000');
      await tap(t, button('확인'));
      expect(find.text('인증번호가 일치하지 않습니다.'), findsOneWidget);
      expect(t.widget<TextField>(field('새 비밀번호')).enabled, isFalse);
      await type(t, '인증번호', DemoMemberApi.demoCode);
      await tap(t, button('확인'));
      await type(t, '새 비밀번호', 'next123!');
      await type(t, '비밀번호 확인', 'next123!');
      await tap(t, button('변경'));
      expect(find.text('비밀번호가 변경되었습니다.'), findsOneWidget);
      await tap(t, button('홈화면으로 이동'));
      expect(title(t), '홈');
      expect(session.value, isNotNull);
    });
  });

  group('마이페이지', () {
    Future<void> open(WidgetTester t, [String? row]) async {
      await start(t, member: true);
      await tap(t, find.text('마이페이지'));
      if (row != null) await tap(t, find.text(row));
    }

    testWidgets('로그아웃을 확인하면 홈으로 간다', (t) async {
      await open(t, '로그아웃');
      await tap(t, button('취소'));
      expect(session.value, isNotNull);
      await tap(t, find.text('로그아웃'));
      await tap(t, button('확인'));
      expect(session.value, isNull);
      expect(title(t), '홈');
    });

    testWidgets('현재 비밀번호가 맞아야 새 비밀번호를 정한다', (t) async {
      await open(t, '내정보 수정 / 탈퇴');
      expect(find.byType(TextField), findsNothing);
      await tap(t, button('비밀번호 재설정'));
      await type(t, '현재 비밀번호', 'wrong');
      await tap(t, button('비밀번호 재설정').last);
      expect(find.text('일치하지 않습니다.'), findsOneWidget);
      await type(t, '현재 비밀번호', DemoMemberApi.demoPassword);
      await tap(t, button('비밀번호 재설정').last);
      await type(t, '새 비밀번호', 'next123!');
      await type(t, '비밀번호 확인', 'next123!');
      await tap(t, button('저장'));
      expect(find.text('비밀번호가 재설정 되었습니다.'), findsOneWidget);
      await tap(t, button('확인'));
      expect(title(t), '내정보 수정');
      await api.checkPassword('next123!');
    });

    testWidgets('비밀번호를 입력한 바텀시트는 바깥을 눌러도 확인한다', (t) async {
      await open(t, '내정보 수정 / 탈퇴');
      await tap(t, button('비밀번호 재설정'));
      await type(t, '현재 비밀번호', 'a');
      await t.tapAt(const Offset(180, 20));
      await t.pumpAndSettle();
      expect(find.text(_leaveAsk), findsOneWidget);
      await tap(t, button('나가기'));
      expect(find.text('현재 비밀번호 확인'), findsNothing);
      expect(title(t), '내정보 수정');
    });

    testWidgets('마케팅 동의는 바로 저장되고 결과를 보인다', (t) async {
      await open(t, '환경설정');
      await tap(t, find.byType(Switch).first);
      expect(find.textContaining('저장되었습니다.'), findsOneWidget);
      expect((await api.consents())[Consent.marketingPush], isTrue);
      await toastGone(t);
    });

    testWidgets('위치기반서비스는 약관에 동의해야 켜진다', (t) async {
      await open(t, '환경설정');
      await tap(t, find.byType(Switch).last);
      await tap(t, button('닫기'));
      expect((await api.consents())[Consent.location], isFalse);
      await tap(t, find.byType(Switch).last);
      await t.ensureVisible(button('동의'));
      await t.pump(LocationSheet.answerWait);
      await tap(t, button('동의'));
      expect((await api.consents())[Consent.location], isTrue);
      await toastGone(t);
    });

    testWidgets('약관 및 정책은 여섯 항목이고 본문이 열린다', (t) async {
      await open(t, '약관 및 정책');
      expect(find.byIcon(Icons.chevron_right), findsNWidgets(6));
      await tap(t, find.text('전자금융거래 이용약관'));
      expect(find.textContaining('[예시] 법무 검토 전'), findsOneWidget);
      expect(find.text('제5조 (결제 취소 및 환불)'), findsOneWidget);
      await systemBack(t);
      expect(title(t), '약관 및 정책');
    });

    testWidgets('약관을 연달아 눌러도 하나만 열리고, 나간 뒤에는 열리지 않는다', (t) async {
      final slow = SlowApi()..gate.complete();
      await start(t, member: true, use: slow);
      unawaited(appNav.push<void>(AppScreen.terms));
      await t.pumpAndSettle();
      slow
        ..gate = Completer<void>()
        ..slowTerms = true;
      await t.tap(find.text('서비스 이용약관'));
      await t.tap(find.text('서비스 이용약관'));
      slow.gate.complete();
      await t.pumpAndSettle();
      expect(button('닫기'), findsOneWidget);
      await t.ensureVisible(button('닫기'));
      await t.pumpAndSettle();
      await tap(t, button('닫기'));
      expect(button('닫기'), findsNothing);
      slow.gate = Completer<void>();
      await t.tap(find.text('서비스 이용약관'));
      await systemBack(t);
      expect(title(t), isNot('약관 및 정책'));
      slow.gate.complete();
      await t.pumpAndSettle();
      expect(button('닫기'), findsNothing);
    });

    testWidgets('오픈소스 라이선스는 앱에 포함된 패키지를 보인다', (t) async {
      LicenseRegistry.addLicense(
        () => Stream.value(
          const LicenseEntryWithLineBreaks(['aaa_test'], 'Test License'),
        ),
      );
      await open(t, '약관 및 정책');
      await t.runAsync(() async {
        await t.tap(find.text('오픈소스 라이선스'));
        await Future<void>.delayed(const Duration(milliseconds: 500));
      });
      await t.pumpAndSettle();
      await tap(t, find.text('aaa_test'));
      expect(find.text('Test License'), findsOneWidget);
    });

    testWidgets('유의사항을 확인해야 탈퇴되고, 진행 중인 주문이 있으면 막는다', (t) async {
      await open(t, '내정보 수정 / 탈퇴');
      await tap(t, find.text('회원탈퇴'));
      expect(find.text('김*영님의 탈퇴 이유'), findsOneWidget);
      await tap(t, button('회원탈퇴 및 데이터 삭제하기'));
      expect(find.text('탈퇴 유의사항 확인을 선택하지 않았습니다.'), findsOneWidget);
      await tap(t, button('확인'));
      await tap(t, find.text('탈퇴 유의사항을 확인했습니다.'));
      api.hasOrderInProgress = true;
      await tap(t, button('회원탈퇴 및 데이터 삭제하기'));
      expect(find.text('진행 중인 주문이나 환불이 있어 탈퇴할 수 없습니다.'), findsOneWidget);
      await tap(t, button('확인'));
      api.hasOrderInProgress = false;
      await tap(t, button('회원탈퇴 및 데이터 삭제하기'));
      await tap(t, button('확인'));
      expect(session.value, isNull);
      expect(title(t), '홈');
      expect(await api.isEmailAvailable(DemoMemberApi.demoEmail), isTrue);
    });
  });

  testWidgets('돌아갈 화면이 없으면 정해진 화면으로 간다(NAV-05)', (t) async {
    await start(t, member: true);
    appNav.replace(AppScreen.settings);
    await t.pumpAndSettle();
    await systemBack(t);
    expect(title(t), '마이페이지');
  });

  /// 회원 정보에 지금 약관으로 동의가 저장된 상태.
  Future<void> agreeAsMember(DemoMemberApi api) => api.saveConsent(
    Consent.location,
    true,
    termsVersion: DemoMemberApi.termsVersion,
  );

  Future<void> resume(WidgetTester t) async {
    t.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
  }

  testWidgets('회원은 환경설정의 동의로 홈이 현재 위치를 쓰고, 끄면 버린다(MBR-46)', (t) async {
    await start(t, member: true);
    location.position = (lat: 37.5665, lng: 126.978);
    appNav.push<void>(AppScreen.settings);
    await t.pumpAndSettle();
    await tap(t, find.byType(Switch).last);
    await t.ensureVisible(button('동의'));
    await t.pump(LocationSheet.answerWait);
    await tap(t, button('동의'));
    await toastGone(t);
    await systemBack(t);
    expect(find.text('현재위치 사용 중'), findsOneWidget);
    expect(
      await LocationStore.records(member: DemoMemberApi.demoEmail),
      isNotEmpty,
    );
    expect(await LocationStore.agreedVersion(), isNull);

    appNav.push<void>(AppScreen.settings);
    await t.pumpAndSettle();
    await tap(t, find.byType(Switch).last);
    await toastGone(t);
    await systemBack(t);
    expect(find.text('설정한 위치가 없습니다'), findsOneWidget);
    expect(
      await LocationStore.records(member: DemoMemberApi.demoEmail),
      isEmpty,
    );
  });

  testWidgets('회원이 홈에서 동의하면 회원 정보에 저장하고, 위치 시트에는 철회가 없다', (t) async {
    await start(t, member: true);
    location.position = (lat: 37.5665, lng: 126.978);
    await tap(t, find.text('설정한 위치가 없습니다'));
    await tap(t, button('현재 위치 사용'));
    await t.ensureVisible(button('동의'));
    await t.pump(LocationSheet.answerWait);
    await tap(t, button('동의'));
    expect(find.text('현재위치 사용 중'), findsOneWidget);
    expect((await api.locationConsent()).agreed, isTrue);
    expect(await LocationStore.agreedVersion(), isNull);
    await tap(t, find.text('현재위치 사용 중'));
    expect(find.text('일시 중지'), findsOneWidget);
    expect(find.text('위치기반서비스 동의 철회'), findsNothing);
  });

  testWidgets('다른 기기에서 철회했거나 약관이 바뀌었으면 앱으로 돌아올 때 위치를 버린다', (t) async {
    await start(t, member: true);
    location.position = (lat: 37.5665, lng: 126.978);
    for (final version in [null, '이전 버전']) {
      await agreeAsMember(api);
      await resume(t);
      expect(find.text('현재위치 사용 중'), findsOneWidget);
      await api.saveConsent(
        Consent.location,
        version != null,
        termsVersion: version,
      );
      await resume(t);
      expect(find.text('설정한 위치가 없습니다'), findsOneWidget);
    }
    appNav.push<void>(AppScreen.settings);
    await t.pumpAndSettle();
    // 끄지 않고 바로 다시 동의한다.
    await tap(t, find.text('바뀐 약관 보기'));
    await t.ensureVisible(button('동의'));
    await t.pump(LocationSheet.answerWait);
    await tap(t, button('동의'));
    await toastGone(t);
    expect(find.text('바뀐 약관 보기'), findsNothing);
    expect(locationConsent.value, isTrue);
    // 약관이 또 바뀌면 동의하지 않고도 끌 수 있다.
    await api.saveConsent(Consent.location, true, termsVersion: '이전 버전');
    await resume(t);
    await tap(t, find.byType(Switch).last);
    expect((await api.locationConsent()).agreed, isFalse);
    await toastGone(t);
  });

  testWidgets('철회할 때 접속이 끝나 있으면 저장되지 않았다고 알린다', (t) async {
    final flaky = FlakyApi();
    await start(t, member: true, use: flaky);
    await agreeAsMember(flaky);
    appNav.push<void>(AppScreen.settings);
    await t.pumpAndSettle();
    flaky.expired = true;
    await tap(t, find.byType(Switch).last);
    expect(find.textContaining('철회가 저장되지 않았습니다'), findsOneWidget);
    await tap(t, button('확인').last);
    expect(find.text(MemberError.signedOut.message), findsOneWidget);
    await tap(t, button('확인'));
    expect(
      await LocationStore.unsavedWithdrawal(DemoMemberApi.demoEmail),
      isTrue,
    );
  });

  testWidgets('동의를 확인하지 못하면 위치를 읽지 않고, 다시 확인되면 읽는다', (t) async {
    final flaky = FlakyApi();
    await start(t, member: true, use: flaky);
    location.position = (lat: 37.5665, lng: 126.978);
    await agreeAsMember(flaky);
    flaky.failLocation = true;
    await resume(t);
    expect(find.text('현재 위치를 확인할 수 없습니다'), findsOneWidget);
    expect(location.reads, 0);
    flaky.failLocation = false;
    await resume(t);
    expect(find.text('현재위치 사용 중'), findsOneWidget);
  });

  group('비회원 때 한 위치 동의(F-LOCSET)', () {
    const ask = '이 기기에서 동의한 위치 서비스 이용을 내 계정에도 적용할까요?';

    Future<void> login(WidgetTester t) async {
      appNav.push<void>(AppScreen.login);
      await t.pumpAndSettle();
      await type(t, '이메일', DemoMemberApi.demoEmail);
      await type(t, '비밀번호', DemoMemberApi.demoPassword);
      await tap(t, button('로그인'));
    }

    for (final apply in [true, false]) {
      testWidgets('로그인하면 한 번 묻고 ${apply ? '적용하면 저장한다' : '적용하지 않으면 저장하지 않는다'}', (
        t,
      ) async {
        await start(t);
        await LocationStore.agree(DemoMemberApi.termsVersion);
        await login(t);
        expect(find.text(ask), findsOneWidget);
        await tap(t, button(apply ? '적용' : '적용 안 함'));
        expect((await api.locationConsent()).agreed, apply);
        // 비회원의 동의는 기기에 유지한다.
        expect(await LocationStore.agreedVersion(), DemoMemberApi.termsVersion);
        session.value = null;
        await t.pumpAndSettle();
        await login(t);
        expect(find.text(ask), findsNothing);
      });
    }

    testWidgets('[적용]을 저장하지 못하면 알린다', (t) async {
      final flaky = FlakyApi()..fail = true;
      await start(t, use: flaky);
      await LocationStore.agree(DemoMemberApi.termsVersion);
      await login(t);
      await tap(t, button('적용'));
      expect(find.text(MemberError.network.message), findsOneWidget);
      expect(await LocationStore.offered(), isFalse);
    });

    testWidgets('묻는 사이 다른 기기에서 철회했으면 [적용]이 덮어쓰지 않는다', (t) async {
      final other = DemoMemberApi();
      await start(t, use: other);
      await LocationStore.agree(DemoMemberApi.termsVersion);
      await login(t);
      expect(find.text(ask), findsOneWidget);
      await other.saveConsent(Consent.location, false);
      await tap(t, button('적용'));
      expect((await other.locationConsent()).agreed, isFalse);
    });

    testWidgets('약관을 보는 사이 로그아웃하면 [동의]를 기기의 동의로 저장하지 않는다', (t) async {
      await start(t, member: true);
      unawaited(askLocationConsent(appNav.navigatorKey.currentContext!));
      await t.pumpAndSettle();
      await t.ensureVisible(button('동의'));
      await t.pump(LocationSheet.answerWait);
      session.value = null;
      await t.pump();
      await tap(t, button('동의'));
      expect(await LocationStore.agreedVersion(), isNull);
      expect(locationConsent.value, isNot(isTrue));
    });

    testWidgets('회원이 철회했거나 약관이 바뀌었거나 기기에 동의가 없으면 묻지 않는다', (t) async {
      await start(t);
      await login(t);
      expect(find.text(ask), findsNothing);
      session.value = null;
      await LocationStore.agree('이전 버전');
      await t.pumpAndSettle();
      await login(t);
      expect(find.text(ask), findsNothing);
      await api.saveConsent(Consent.location, false);
      session.value = null;
      await LocationStore.agree(DemoMemberApi.termsVersion);
      await t.pumpAndSettle();
      await login(t);
      expect(find.text(ask), findsNothing);
      expect((await api.locationConsent()).agreed, isFalse);
    });
  });

  testWidgets('탈퇴하면 기기의 위치 동의 기록과 확인자료도 파기한다(MBR-37)', (t) async {
    await start(t, member: true);
    await LocationStore.agree(DemoMemberApi.termsVersion);
    await LocationStore.record();
    await LocationStore.record(member: DemoMemberApi.demoEmail);
    appNav.push<void>(AppScreen.withdraw);
    await t.pumpAndSettle();
    await tap(t, find.text('탈퇴 유의사항을 확인했습니다.'));
    await tap(t, button('회원탈퇴 및 데이터 삭제하기'));
    await tap(t, button('확인'));
    expect(session.value, isNull);
    expect(await LocationStore.agreedVersion(), isNull);
    expect(await LocationStore.records(), isEmpty);
    expect(
      await LocationStore.records(member: DemoMemberApi.demoEmail),
      isEmpty,
    );
    expect(await LocationStore.history(), isEmpty);
  });

  testWidgets('서버가 답하지 않아도 환경설정에서 위치 동의를 끄면 앱은 위치를 쓰지 않는다', (t) async {
    final flaky = FlakyApi();
    await start(t, member: true, use: flaky);
    location.position = (lat: 37.5665, lng: 126.978);
    await agreeAsMember(flaky);
    await resume(t);
    appNav.push<void>(AppScreen.settings);
    await t.pumpAndSettle();
    flaky.fail = true;
    await tap(t, find.byType(Switch).last);
    await tap(t, button('확인'));
    expect(t.widget<Switch>(find.byType(Switch).last).value, isTrue);
    await systemBack(t);
    await resume(t);
    expect(find.text('설정한 위치가 없습니다'), findsOneWidget);
  });

  testWidgets('약관이 떠 있을 때 조회에 실패하면 [취소]로 약관과 화면을 차례로 나간다', (t) async {
    final flaky = FlakyApi();
    await start(t, use: flaky);
    flaky.failTerms = TermsType.marketing;
    flaky.failGate = Completer<void>();
    await t.tap(button('회원가입'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await tap(t, find.text('개인정보처리방침').last);
    flaky.failGate!.complete();
    await t.pumpAndSettle();
    await tap(t, button('취소'));
    await tap(t, button('취소'));
    expect(title(t), '로그인');
    expect(button('다시 시도'), findsNothing);
  });

  testWidgets('나가는 중인 화면의 조회 오류는 알리지 않는다', (t) async {
    final flaky = FlakyApi()..loading = Completer<void>();
    await start(t, member: true, use: flaky);
    appNav.push<void>(AppScreen.settings);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    appNav.back();
    await t.pump();
    flaky.loading!.completeError(MemberError.network);
    await t.pump(const Duration(milliseconds: 50));
    await t.pumpAndSettle();
    expect(button('다시 시도'), findsNothing);
    expect(title(t), '홈');
  });

  testWidgets('회원가입 · 탈퇴를 연달아 눌러도 한 번만 보내고, 기다리는 사이 약관이 열리지 않는다', (t) async {
    final flaky = FlakyApi();
    await start(t, use: flaky);
    await tap(t, button('회원가입'));
    await type(t, '이메일', 'new@whale.test');
    await tap(t, button('중복확인'));
    await type(t, '비밀번호', 'abcd123!');
    await type(t, '비밀번호 확인', 'abcd123!');
    await type(t, '이름', '홍길동');
    await type(t, '휴대폰번호', '010-1234-5678');
    await tap(t, button('인증번호 받기'));
    await type(t, '인증번호', '1234');
    await tap(t, button('확인'));
    await tap(t, find.text('전체 동의'));
    flaky.termsGate = Completer<void>();
    await t.tap(find.text('개인정보처리방침').last);
    await t.pump();
    flaky.signUpGate = Completer<void>();
    final signUp = t.widget<TextButton>(button('회원가입')).onPressed!;
    signUp();
    signUp();
    flaky.termsGate!.complete();
    await t.pumpAndSettle();
    expect(button('닫기'), findsNothing);
    flaky.signUpGate!.complete();
    await t.pumpAndSettle();
    expect(flaky.signUps, 1);
    expect(find.text('회원가입이 완료되었습니다'), findsOneWidget);

    appNav.goTab(AppScreen.home);
    appNav.push<void>(AppScreen.withdraw);
    await t.pumpAndSettle();
    await tap(t, find.text('탈퇴 유의사항을 확인했습니다.'));
    final withdraw = t.widget<TextButton>(button('회원탈퇴 및 데이터 삭제하기')).onPressed!;
    withdraw();
    withdraw();
    await t.pumpAndSettle();
    expect(flaky.withdrawals, 1);
    await tap(t, button('확인'));
  });

  testWidgets('탈퇴하면 기기의 마지막 주소와 최근 검색어도 지운다', (t) async {
    await start(t, member: true);
    const place = Place.address('서울 중구 세종대로 110', 37.5665, 126.978);
    await LocationStore.saveAddress(place);
    await RecentSearches.add('라떼');
    homeLocation.set((place: place, failed: false));
    appNav.push<void>(AppScreen.withdraw);
    await t.pumpAndSettle();
    await tap(t, find.text('탈퇴 유의사항을 확인했습니다.'));
    await tap(t, button('회원탈퇴 및 데이터 삭제하기'));
    await tap(t, button('확인'));
    expect(await LocationStore.savedAddress(), isNull);
    expect(await RecentSearches.load(), isEmpty);
    expect(homeLocation.place, isNull);
    final p = await SharedPreferences.getInstance();
    expect(p.getKeys().where((k) => k.startsWith('place.')), isEmpty);
  });

  testWidgets('작은 화면과 큰 글자에서도 넘치지 않는다', (t) async {
    await start(t, member: true);
    t.view.physicalSize = const Size(320, 568);
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    // 회원 화면만 본다. 점포 · 홈 화면은 각자의 시험에서 본다.
    await t.pumpAndSettle();
    t.takeException();
    for (final s in [
      AppScreen.login,
      AppScreen.signUp,
      AppScreen.signUpDone,
      AppScreen.findAccount,
      AppScreen.editInfo,
      AppScreen.withdraw,
      AppScreen.settings,
      AppScreen.terms,
    ]) {
      appNav.push<void>(s);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: s.name);
    }
  });

  testWidgets('서버가 접속을 끝내면 회원 화면을 닫고 홈에서 한 번 알린다', (t) async {
    final slow = SlowApi()..gate.complete();
    await start(t, member: true, use: slow);
    appNav.goTab(AppScreen.myPage);
    await t.pumpAndSettle();
    slow.ended = true;
    unawaited(appNav.push<void>(AppScreen.settings));
    await t.pumpAndSettle();
    expect(session.value, isNull);
    expect(find.text(MemberError.signedOut.message), findsOneWidget);
    await t.tap(find.text('확인'));
    await t.pumpAndSettle();
    expect(find.text(MemberError.signedOut.message), findsNothing);
    expect(appNav.tab.value, AppScreen.home);
    expect(find.byType(HomeTab), findsOneWidget);
  });

  group('위치 권한', () {
    const off = '기기 설정에서 위치정보 권한이 꺼져 있어 위치정보 서비스를 쓸 수 없습니다.';
    Future<void> open(WidgetTester t, LocationPermission permission) async {
      await start(t, member: true);
      location.current = permission;
      unawaited(appNav.push<void>(AppScreen.settings));
      await t.pumpAndSettle();
    }

    testWidgets('켜져 있으면 안내하지 않는다', (t) async {
      await open(t, LocationPermission.whileInUse);
      expect(find.text(off), findsNothing);
    });

    testWidgets('꺼져 있으면 안내하고, 허용하면 사라진다', (t) async {
      await open(t, LocationPermission.denied);
      expect(find.text(off), findsOneWidget);
      await tap(t, button('위치 권한 허용'));
      expect(find.text(off), findsNothing);
      expect(location.settingsOpened, 0);
    });

    void resume(WidgetTester t) {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    }

    testWidgets('더 물을 수 없으면 기기 설정을 열고, 켜고 돌아오면 사라진다', (t) async {
      await open(t, LocationPermission.denied);
      location.afterRequest = LocationPermission.deniedForever;
      await tap(t, button('위치 권한 허용'));
      expect(location.settingsOpened, 0);
      resume(t); // 권한 창이 닫힐 때
      await t.pumpAndSettle();
      await tap(t, button('기기 설정 열기'));
      expect(location.settingsOpened, 1);
      resume(t); // 켜지 않고 돌아왔을 때
      await t.pumpAndSettle();
      expect(button('기기 설정 열기'), findsOneWidget);

      location.current = LocationPermission.whileInUse;
      resume(t);
      await t.pumpAndSettle();
      expect(find.text(off), findsNothing);
    }, variant: TargetPlatformVariant.mobile());

    testWidgets('한 번 거부하면 Android 는 다시 묻고 iOS 는 기기 설정을 연다', (t) async {
      await open(t, LocationPermission.denied);
      location.afterRequest = LocationPermission.denied;
      await tap(t, button('위치 권한 허용'));
      final ios = defaultTargetPlatform == TargetPlatform.iOS;
      expect(button(ios ? '기기 설정 열기' : '위치 권한 허용'), findsOneWidget);
    }, variant: TargetPlatformVariant.mobile());

    testWidgets('연달아 눌러도 권한을 한 번만 묻는다', (t) async {
      await open(t, LocationPermission.denied);
      await t.tap(button('위치 권한 허용'));
      await t.tap(button('위치 권한 허용'));
      await t.pumpAndSettle();
      expect(location.requests, 1);
    });
  });

  testWidgets('마케팅 약관이 바뀌었으면 새 약관에 동의해야 켜진다', (t) async {
    final slow = SlowApi()..gate.complete();
    await start(t, member: true, use: slow);
    unawaited(appNav.push<void>(AppScreen.settings));
    await t.pumpAndSettle();
    slow.marketingVersion = 'v2';
    Future<void> tapSwitch() async {
      await t.tap(find.byType(Switch).at(1));
      await t.pumpAndSettle();
    }

    await tapSwitch();
    await t.tap(find.text('확인'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('닫기'));
    await t.tap(find.text('닫기'));
    await t.pumpAndSettle();
    expect(slow.saved, isEmpty);
    // 본문을 보고도 동의하지 않았으면 다시 물어야 한다.
    await tapSwitch();
    expect(slow.saved, isEmpty);
    await t.ensureVisible(find.text('동의'));
    await t.pump(LocationSheet.answerWait);
    await t.tap(find.text('동의'));
    await t.pumpAndSettle();
    expect(slow.saved, ['v2']);
    await toastGone(t);
  });
}
