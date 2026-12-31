import 'dart:async';

import 'package:flutter/widgets.dart';

import '../navigation/app_nav.dart';
import '../navigation/screens.dart';
import '../search/search_screen.dart' show RecentSearches;
import 'member_api.dart';

/// 지금 로그인한 회원. null 이면 비회원이다.
class MemberSession extends ValueNotifier<Member?> {
  MemberSession(this.api, [super.member]) {
    api.onSignedOut = _onSignedOut;
    // 자동로그인으로 복원된 회원도 기기의 회원 표시를 맞춘다.
    final member = value;
    if (member != null) unawaited(RecentSearches.signedIn(member.email));
  }

  final MemberApi api;

  /// 로그인 · 로그아웃 · 탈퇴로 회원이 바뀌면 최근 검색어를 맞춘다(F-STRSCH).
  @override
  set value(Member? next) {
    final before = super.value;
    super.value = next;
    if (next != null) {
      unawaited(RecentSearches.signedIn(next.email));
    } else if (before != null) {
      unawaited(RecentSearches.signedOut());
    }
  }

  /// 서버가 접속을 끝냈으면 회원 화면과 바텀시트를 닫고 홈에서 알린다.
  /// 로그아웃이 아니므로 최근 검색어는 그대로다 — 다른 회원이 로그인하면 그때 지운다.
  void _onSignedOut() {
    if (value == null) return;
    super.value = null;
    if (!appNav.isReady) return;
    appNav.goTab(AppScreen.home);
    unawaited(appNav.alert(MemberError.signedOut.message));
  }
}

class MemberScope extends InheritedNotifier<MemberSession> {
  const MemberScope({
    super.key,
    required MemberSession session,
    required super.child,
  }) : super(notifier: session);

  /// 로그인 상태가 바뀌면 화면을 다시 그린다.
  static MemberSession of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MemberScope>()!.notifier!;

  /// 버튼을 눌렀을 때처럼 한 번만 읽는다.
  static MemberSession read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<MemberScope>()!.notifier!;
}

/// 화면을 여는 데 필요한 값을 불러온다. 실패하면 다시 시도하거나 화면을 나간다. 나가면 null 이다.
Future<T?> loadOrLeave<T>(State state, Future<T> Function() load) async {
  while (true) {
    try {
      return await load();
    } on MemberError catch (e) {
      // 접속이 끝난 것은 MemberSession 이 알리고 화면을 닫는다.
      if (!state.mounted || e == MemberError.signedOut) return null;
      // 닫히는 중에도 mounted 는 참이다. 이미 나간 화면의 오류는 알리지 않는다.
      final route = ModalRoute.of(state.context);
      if (route?.isActive == false) return null;
      if (await appNav.confirm(e.message, ok: '다시 시도')) continue;
      if (!state.mounted) return null;
      // 그사이 위에 다른 창(약관)이 떠 있으면 그 창만 닫고 다시 불러온다. 닫지 않으면 실패할 때마다 같은 창이 되풀이된다.
      if (route?.isCurrent == false) {
        appNav.close();
        continue;
      }
      appNav.close();
      return null;
    }
  }
}
