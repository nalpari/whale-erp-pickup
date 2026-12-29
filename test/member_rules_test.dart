import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/member/demo_member_api.dart';
import 'package:pickup/member/member_api.dart';
import 'package:pickup/member/member_rules.dart';

void main() {
  test('비밀번호는 영문 · 숫자 · 특수문자를 모두 포함한 8~20자', () {
    expect(isPassword('abcd123!'), isTrue);
    expect(isPassword('abc123!'), isFalse);
    expect(isPassword('${'a' * 18}1!'), isTrue);
    expect(isPassword('${'a' * 19}1!'), isFalse);
    expect(isPassword('abcdefg!'), isFalse);
    expect(isPassword('12345678!'), isFalse);
    expect(isPassword('abcd1234'), isFalse);
    expect(isPassword('abcd 123!'), isFalse);
  });

  test('가림 표시', () {
    expect(maskName('김지영'), '김*영');
    expect(maskName('김영'), '김*');
    expect(maskName('남궁지영'), '남**영');
    expect(maskPhone('01012345678'), '010-****-5678');
    expect(maskPhone('0111234567'), '011-****-4567');
    expect(formatPhone('0111234567'), '011-123-4567');
    expect(maskEmail('kj12345@naver.com'), 'kj***@naver.com');
    expect(maskEmail('ab@naver.com'), 'a***@naver.com');
  });

  group('로컬 확인용 서버', () {
    late DateTime now;
    late DemoMemberApi api;
    setUp(() {
      now = DateTime(2026, 12, 23, 10);
      api = DemoMemberApi(now: () => now);
    });

    Future<void> wrong() => api.login('no@whale.test', 'x', keep: false);

    test('5회 틀리면 5분 동안 로그인할 수 없다', () async {
      for (var i = 0; i < 4; i++) {
        await expectLater(wrong(), throwsA(MemberError.loginFailed));
      }
      await expectLater(wrong(), throwsA(MemberError.loginLocked));
      now = now.add(const Duration(minutes: 4, seconds: 59));
      await expectLater(
        api.login(
          DemoMemberApi.demoEmail,
          DemoMemberApi.demoPassword,
          keep: false,
        ),
        throwsA(MemberError.loginLocked),
      );
      now = now.add(const Duration(seconds: 1));
      await api.login(
        DemoMemberApi.demoEmail,
        DemoMemberApi.demoPassword,
        keep: false,
      );
    });

    test('비밀번호를 바꾼 뒤에도 재발송 제한이 이어지고 쓴 번호는 무효다', () async {
      const email = DemoMemberApi.demoEmail;
      await api.sendResetCode(email);
      await api.resetPassword(email, DemoMemberApi.demoCode, 'next123!');
      await expectLater(
        api.sendResetCode(email),
        throwsA(MemberError.codeTooSoon),
      );
      await expectLater(
        api.verifyResetCode(email, DemoMemberApi.demoCode),
        throwsA(MemberError.codeExpired),
      );
    });

    test('가입하지 않은 이메일도 인증번호 발송은 같은 답이다', () async {
      await api.sendResetCode('no@whale.test');
      await expectLater(
        api.verifyResetCode('no@whale.test', DemoMemberApi.demoCode),
        throwsA(MemberError.codeMismatch),
      );
    });

    test('인증번호는 1분 안에 재발송하지 않고 5회 틀리거나 10분이 지나면 무효다', () async {
      const email = DemoMemberApi.demoEmail;
      await api.sendResetCode(email);
      await expectLater(
        api.sendResetCode(email),
        throwsA(MemberError.codeTooSoon),
      );
      for (var i = 0; i < 4; i++) {
        await expectLater(
          api.verifyResetCode(email, '000000'),
          throwsA(MemberError.codeMismatch),
        );
      }
      for (final code in ['000000', DemoMemberApi.demoCode]) {
        await expectLater(
          api.verifyResetCode(email, code),
          throwsA(MemberError.codeLocked),
        );
      }
      now = now.add(const Duration(minutes: 1));
      await api.sendResetCode(email);
      now = now.add(const Duration(minutes: 10, seconds: 1));
      await expectLater(
        api.verifyResetCode(email, DemoMemberApi.demoCode),
        throwsA(MemberError.codeExpired),
      );
    });
  });
}
