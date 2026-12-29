import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/member/member_api.dart';
import 'package:pickup/member/terms_draft.dart';

void main() {
  test('오픈소스를 뺀 모든 약관에 예시 표시와 본문이 있다', () {
    for (final type in TermsType.values) {
      if (type == TermsType.openSource) continue;
      expect(termsDraft[type], startsWith('[예시]'), reason: type.name);
      expect(termsDraft[type]!.length, greaterThan(300), reason: type.name);
    }
  });

  test('취소와 환불은 주문 정책과 같다', () {
    expect(termsDraft[TermsType.service], contains('접수하기 전까지 앱에서 주문을 취소'));
    expect(termsDraft[TermsType.finance], contains('부분 환불은 제공하지 않습니다'));
  });

  test('1차 범위가 아니거나 정책과 다른 말이 없다', () {
    final banned = RegExp('포인트|쿠폰|스탬프|카드 등록|고객센터|조리 시작|뉴스레터');
    for (final entry in termsDraft.entries) {
      expect(banned.hasMatch(entry.value), isFalse, reason: entry.key.name);
    }
  });
}
