import 'package:flutter/foundation.dart';
import 'package:pickup/main.dart';
import 'package:pickup/member/demo_member_api.dart';
import 'package:pickup/member/member_api.dart';
import 'package:pickup/member/member_scope.dart';

/// 회원으로 시작해 홈이 첫 화면인 앱.
PickupApp memberApp({bool location = false}) => PickupApp(
  key: UniqueKey(),
  session: MemberSession(
    _Api(location),
    const Member(email: 'a@whale.test', name: '김지영', phone: '01012345678'),
  ),
);

/// 비회원으로 시작해 로그인 화면이 첫 화면인 앱.
PickupApp guestApp() =>
    PickupApp(key: UniqueKey(), session: MemberSession(DemoMemberApi()));

/// 로그인을 거치지 않아 저장할 회원이 없다. 동의 저장은 받기만 한다.
class _Api extends DemoMemberApi {
  _Api(this._location);

  final bool _location;

  @override
  Future<DateTime> saveConsent(
    Consent consent,
    bool agreed, {
    String? termsVersion,
  }) async => DateTime.now();

  @override
  Future<({bool agreed, DateTime? changedAt, String? version})>
  locationConsent() async =>
      (agreed: _location, changedAt: null, version: DemoMemberApi.termsVersion);
}
