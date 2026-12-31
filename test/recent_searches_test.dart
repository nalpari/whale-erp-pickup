import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/member/demo_member_api.dart';
import 'package:pickup/member/member_api.dart';
import 'package:pickup/member/member_scope.dart';
import 'package:pickup/search/search_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 최근 검색어는 로그아웃 · 탈퇴 · 다른 회원 로그인 때 지우고, 비회원 로그인 · 접속 만료 때는 그대로다(F-STRSCH).
const a = Member(email: 'a@example.com', name: '가', phone: '01000000001');
const b = Member(email: 'b@example.com', name: '나', phone: '01000000002');

Future<List<String>> settled() async {
  await pumpEventQueue();
  return RecentSearches.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MemberSession session;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    session = MemberSession(DemoMemberApi());
  });

  test('비회원으로 찾다가 로그인하면 그대로다', () async {
    await RecentSearches.add('라떼');
    session.value = a;
    expect(await settled(), ['라떼']);
  });

  test('로그아웃하면 지운다', () async {
    session.value = a;
    await settled();
    await RecentSearches.add('라떼');
    session.value = null;
    expect(await settled(), isEmpty);
  });

  test('접속이 만료되면 그대로이고, 같은 회원이 다시 들어와도 그대로다', () async {
    session.value = a;
    await settled();
    await RecentSearches.add('라떼');
    session.api.onSignedOut!();
    expect(session.value, isNull);
    expect(await settled(), ['라떼']);
    session.value = a;
    expect(await settled(), ['라떼']);
  });

  test('접속이 만료된 뒤 다른 회원이 들어오면 지운다', () async {
    session.value = a;
    await settled();
    await RecentSearches.add('라떼');
    session.api.onSignedOut!();
    session.value = b;
    expect(await settled(), isEmpty);
  });

  test('앞 회원의 것이 남은 채 앱을 다시 켜고 다른 회원이 들어오면 지운다', () async {
    session.value = a;
    await settled();
    await RecentSearches.add('라떼');
    // 자동로그인 없이 다시 켰다 — 비회원으로 시작한다.
    session = MemberSession(DemoMemberApi());
    session.value = b;
    expect(await settled(), isEmpty);
  });

  test('자동로그인으로 복원된 회원도 기억해, 접속 만료 뒤 다른 회원이 들어오면 지운다', () async {
    await RecentSearches.add('라떼');
    session = MemberSession(DemoMemberApi(), a);
    await settled();
    session.api.onSignedOut!();
    session.value = b;
    expect(await settled(), isEmpty);
  });

  test('이메일은 대소문자 · 앞뒤 빈칸이 달라도 같은 회원이다', () async {
    session.value = a;
    await settled();
    await RecentSearches.add('라떼');
    session.api.onSignedOut!();
    session.value = const Member(
      email: ' A@Example.com',
      name: '가',
      phone: '01000000001',
    );
    expect(await settled(), ['라떼']);
  });

  test('기기에 이메일을 그대로 남기지 않는다', () async {
    session.value = a;
    await settled();
    final p = await SharedPreferences.getInstance();
    for (final k in p.getKeys()) {
      expect('${p.get(k)}', isNot(contains('example.com')));
    }
  });
}
