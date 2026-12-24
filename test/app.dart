import 'package:flutter/foundation.dart';
import 'package:pickup/main.dart';
import 'package:pickup/member/demo_member_api.dart';
import 'package:pickup/member/member_api.dart';
import 'package:pickup/member/member_scope.dart';

/// 회원으로 시작해 홈이 첫 화면인 앱.
PickupApp memberApp() => PickupApp(
  key: UniqueKey(),
  session: MemberSession(
    DemoMemberApi(),
    const Member(email: 'a@whale.test', name: '김지영', phone: '01012345678'),
  ),
);
