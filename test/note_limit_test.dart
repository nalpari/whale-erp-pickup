import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/widgets/note_sheet.dart';

TextEditingValue _v(String text) => TextEditingValue(
  text: text,
  selection: TextSelection.collapsed(offset: text.length),
);

void main() {
  const max = 10;

  test('넘치지 않으면 그대로다', () {
    expect(limitNote(_v('가나'), _v('가나다'), max).text, '가나다');
  });

  test('한 번에 길게 붙여 넣으면 자리만큼 자른다', () {
    expect(limitNote(_v(''), _v('가' * 15), max).text, '가' * 10);
  });

  test('가득 찬 글 가운데에 넣어도 끝 글자가 지워지지 않는다', () {
    final old = _v('0123456789');
    expect(limitNote(old, _v('01234X56789'), max).text, '0123456789');
  });

  test('선택한 글을 더 긴 글로 바꿔 붙여 넣으면 자리만큼 들어간다', () {
    // 「2345」를 선택하고 「ABCDEFG」를 붙여 넣었다 — 남는 자리는 4 칸이다.
    final r = limitNote(_v('0123456789'), _v('01ABCDEFG6789'), max);
    expect(r.text, '01ABCD6789');
    expect(r.selection.baseOffset, 6);
  });

  test('이모지는 코드 포인트로 센다', () {
    final r = limitNote(_v(''), _v('😀' * 12), max);
    expect(r.text.runes.length, 10);
  });
}
