import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/store/hours_text.dart';
import 'package:pickup/store/option_pick.dart';
import 'package:pickup/store/store_models.dart';
import 'package:pickup/widgets/format.dart';

DayHours _h(String day, [String? open, String? close, bool next = false]) =>
    DayHours(day: day, openTime: open, closeTime: close, closesNextDay: next);

void main() {
  group('영업시간 문구(SIF-10 · 11 · 15)', () {
    test('같은 시간의 요일을 월 → 일 순서로 모으고 휴무일을 적는다', () {
      final hours = [
        for (final d in ['MON', 'TUE', 'WED', 'THU']) _h(d, '07:30', '21:00'),
        const DayHours(day: 'FRI', isRegularHoliday: true),
        _h('SAT', '12:00', '18:30'),
        const DayHours(day: 'SUN', isRegularHoliday: true),
      ];
      expect(hoursLines(hours), ['월화수목 07:30~21:00', '토 12:00~18:30']);
      expect(holidayText(hours), '금, 일');
    });

    test('떨어진 요일도 시간이 같으면 한 줄, 익일 마감과 24시간', () {
      final hours = [
        _h('MON', '09:00', '18:00'),
        const DayHours(
          day: 'TUE',
          isOpen24Hours: true,
          openTime: '00:00',
          closeTime: '00:00',
        ),
        _h('WED', '09:00', '18:00'),
        _h('FRI', '18:00', '02:00', true),
        _h('SAT'),
      ];
      expect(hoursLines(hours), [
        '월수 09:00~18:00',
        '화 24시간',
        '금 18:00~익일 02:00',
      ]);
      expect(holidayText(hours), '연중무휴');
    });

    test('영업시간이 없으면 휴무일 줄도 없다', () {
      expect(hoursLines(const []), isEmpty);
      expect(
        holidayText([const DayHours(day: 'SUN', isRegularHoliday: true)]),
        isNull,
      );
    });

    test('브레이크 타임은 값이 있는 묶음만, 자정을 넘으면 익일', () {
      expect(
        breakLines(
          (start: '15:00', end: '16:00'),
          (start: '23:30', end: '00:30'),
        ),
        ['평일 15:00~16:00', '주말 23:30~익일 00:30'],
      );
      expect(breakLines(null, null), isEmpty);
    });
  });

  group('옵션 금액(MNU-05 · 07)', () {
    const shot = MenuOption(
      id: 1,
      name: '샷 추가',
      extraPriceAmount: 500,
      maxQuantity: 5,
      defaultQuantity: 2,
      isDefault: true,
    );
    const syrup = MenuOption(
      id: 2,
      name: '시럽',
      extraPriceAmount: 300,
      maxQuantity: 5,
    );
    const ice = MenuOption(id: 3, name: 'ICE', extraPriceAmount: 1300);
    const hot = MenuOption(
      id: 4,
      name: 'HOT',
      extraPriceAmount: 1300,
      isDefault: true,
      isSoldOut: true,
    );

    test('기본 수량을 넘긴 개수마다 더하고, 밑으로 내려도 줄지 않는다', () {
      final pick = OptionPick([
        const OptionSet(name: '추가', isMultiple: true, options: [shot]),
      ]);
      expect(pick.qtyOf(0, shot), 2);
      expect(pick.optionsAmount, 0);
      pick.step(0, shot, 1);
      expect(pick.optionsAmount, 500);
      pick.step(0, shot, 1);
      expect(pick.optionsAmount, 1000);
      pick
        ..step(0, shot, -1)
        ..step(0, shot, -1)
        ..step(0, shot, -1);
      expect((pick.qtyOf(0, shot), pick.optionsAmount), (1, 0));
      expect(pick.canStep(0, shot, -1), isFalse);
    });

    test('기본 수량이 없는 수량 옵션은 0에서 시작하고 수량과 상관없이 한 번', () {
      final pick = OptionPick([
        const OptionSet(name: '추가', isMultiple: true, options: [syrup]),
      ]);
      expect(pick.optionsAmount, 0);
      pick
        ..step(0, syrup, 1)
        ..step(0, syrup, 1);
      expect(pick.optionsAmount, 300);
    });

    test('스펙 예: 아메리카노 4,500원 · 샷 3개 · 수량 2 → 10,000원', () {
      final pick =
          OptionPick([
              const OptionSet(name: '추가', isMultiple: true, options: [shot]),
            ])
            ..step(0, shot, 1)
            ..count = 2;
      expect(won(pick.total(4500)), '10,000원');
    });

    test('필수 라디오: 품절 기본 선택은 선택하지 않은 채로 시작하고, 선택하면 해제할 수 없다', () {
      final pick = OptionPick([
        const OptionSet(name: '온도', isRequired: true, options: [hot, ice]),
      ]);
      expect(pick.requiredPicked, isFalse);
      pick.toggle(0, hot);
      expect(pick.requiredPicked, isFalse);
      pick.toggle(0, ice);
      expect((pick.requiredPicked, pick.optionsAmount), (true, 1300));
      pick.toggle(0, ice);
      expect(pick.qtyOf(0, ice), 1);
    });

    test('하나만 선택하는 SET 은 다른 옵션을 선택하면 앞의 것이 해제된다', () {
      const a = MenuOption(id: 5, name: '보통');
      const b = MenuOption(id: 6, name: '특대', extraPriceAmount: 300);
      final pick =
          OptionPick([
              const OptionSet(name: '사이즈', options: [a, b]),
            ])
            ..toggle(0, a)
            ..toggle(0, b);
      expect((pick.qtyOf(0, a), pick.qtyOf(0, b)), (0, 1));
    });

    test('수량 −/+ 도 줄 누르기와 같은 규칙: 필수 라디오는 − 로 해제되지 않고, 0 에서 + 는 기본 수량부터', () {
      const one = MenuOption(id: 7, name: '1샷', maxQuantity: 3);
      const base = MenuOption(
        id: 8,
        name: '시럽',
        extraPriceAmount: 200,
        maxQuantity: 5,
        defaultQuantity: 2,
      );
      final pick = OptionPick([
        const OptionSet(name: '샷', isRequired: true, options: [one]),
        const OptionSet(name: '추가', isMultiple: true, options: [base]),
      ]);
      pick.step(0, one, 1);
      expect((pick.qtyOf(0, one), pick.canStep(0, one, -1)), (1, false));
      pick.step(1, base, 1);
      expect((pick.qtyOf(1, base), pick.optionsAmount), (2, 0));
      expect(pick.canStep(1, base, 1), true);
      // 기본 수량이 있는 옵션은 줄 · 체크박스를 눌러도 해제되지 않는다(MNU-07).
      pick.toggle(1, base);
      expect(pick.qtyOf(1, base), 2);
    });
  });

  test('전화번호 표기는 관리자 웹과 같다', () {
    expect(
      [
        '01077813302',
        '0311234567',
        '0212345678',
        '021234567',
        '050720331334',
        '05012345678',
        '0507203313345',
        '010-1234',
      ].map(phone),
      [
        '010-7781-3302',
        '031-123-4567',
        '02-1234-5678',
        '02-123-4567',
        '0507-2033-1334',
        '050-1234-5678',
        '0507203313345',
        '010-1234',
      ],
    );
  });

  test('금액 표기', () {
    expect(
      [won(0), won(500), won(12000), won(1234567)],
      ['0원', '500원', '12,000원', '1,234,567원'],
    );
  });
}
