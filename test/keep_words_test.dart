import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/widgets/app_theme.dart';
import 'package:pickup/widgets/buttons.dart';
import 'package:pickup/widgets/keep_words.dart';
import 'package:pickup/widgets/layer_popup.dart';

const _joiner = '\u2060';

Future<void> _show(
  WidgetTester tester,
  Widget child, {
  double width = 227,
  double text = 1,
}) async {
  // 줄바꿈이 글자 너비에 달려 있어 실제 글꼴로 잰다.
  await tester.runAsync(
    () => (FontLoader(
      AppText.family,
    )..addFont(rootBundle.load('assets/fonts/Pretendard-Regular.otf'))).load(),
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(text)),
        child: Material(
          child: Center(
            child: SizedBox(width: width, child: child),
          ),
        ),
      ),
    ),
  );
}

RenderParagraph _paragraph(WidgetTester tester, [Finder? of]) =>
    tester.renderObject(
      of == null
          ? find.byType(RichText)
          : find.descendant(of: of, matching: find.byType(RichText)).first,
    );

/// 화면에 그린 줄. 붙임 문자는 뺀다.
List<String> _lines(RenderParagraph p) {
  final text = p.text.toPlainText(includeSemanticsLabels: false);
  final painter = TextPainter(
    text: p.text,
    textAlign: p.textAlign,
    textDirection: p.textDirection,
    textScaler: p.textScaler,
    maxLines: p.maxLines,
  )..layout(maxWidth: p.constraints.maxWidth);
  addTearDown(painter.dispose);
  final lines = <String>[];
  for (var at = 0; at < text.length;) {
    final line = painter.getLineBoundary(TextPosition(offset: at));
    if (line.end <= at) break;
    lines.add(text.substring(at, line.end).replaceAll(_joiner, '').trim());
    at = line.end;
  }
  return lines;
}

void main() {
  testWidgets('삭제 확인 팝업의 글이 띄어쓰기에서만 줄이 바뀐다', (tester) async {
    await _show(
      tester,
      width: 275,
      LayerPopup(
        title: '주문 내역에서 정말로 삭제하시겠습니까?',
        body: const TextSpan(text: '삭제한 주문은 영수증도 다시 볼 수 없습니다.'),
        onOk: () {},
      ),
    );
    List<String> lines(String text) => _lines(
      _paragraph(
        tester,
        find.ancestor(
          of: find.text(text),
          matching: find.byType(KeepWordsText),
        ),
      ),
    );
    expect(lines('주문 내역에서 정말로 삭제하시겠습니까?'), ['주문 내역에서 정말로', '삭제하시겠습니까?']);
    expect(lines('삭제한 주문은 영수증도 다시 볼 수 없습니다.'), [
      '삭제한 주문은 영수증도 다시 볼 수',
      '없습니다.',
    ]);
  });

  testWidgets('자간이 있어도 글 너비와 높이가 그대로다', (tester) async {
    for (final style in [
      AppText.popupTitle,
      AppText.popupBody,
      AppText.emptyTitle,
      AppText.item,
      AppText.itemSub,
    ]) {
      for (final text in ['삭제하시겠습니까? 10,000원', '영문+숫자+특수문자 8~20자 AV To']) {
        await _show(
          tester,
          width: 700,
          Column(
            children: [
              Text(text, style: style),
              KeepWordsText(text, style: style),
            ],
          ),
        );
        final [a, b] = tester
            .renderObjectList<RenderParagraph>(find.byType(RichText))
            .map((p) => p.size)
            .toList();
        expect(b.width, closeTo(a.width, 0.01), reason: text);
        expect(b.height, a.height, reason: text);
      }
    }
  });

  testWidgets('칸보다 긴 단어는 단어 안에서 바뀌고 넘치지 않는다', (tester) async {
    for (final word in [
      '세상에서가장이름이긴커피생활서울특별시중구무교동본점',
      'very.long.address.for.whale.pickup.customer@example-company.com',
    ]) {
      for (final scale in [1.0, 2.0]) {
        await _show(
          tester,
          width: 120,
          text: scale,
          KeepWordsText(word, style: AppText.item),
        );
        expect(tester.takeException(), isNull);
        final p = _paragraph(tester);
        final lines = _lines(p);
        expect(lines.length, greaterThan(1));
        expect(lines.join(), word);
        for (final box in p.getBoxesForSelection(
          TextSelection(
            baseOffset: 0,
            extentOffset: p.text
                .toPlainText(includeSemanticsLabels: false)
                .length,
          ),
        )) {
          expect(box.right, lessThanOrEqualTo(120.5));
        }
      }
    }
  });

  testWidgets('화면 읽기에는 원래 글을 전달한다', (tester) async {
    final handle = tester.ensureSemantics();
    const text = '픽업번호 : 100번입니다. 👨‍👩‍👧 가족';
    await _show(
      tester,
      const KeepWordsText.rich(
        TextSpan(
          children: [
            TextSpan(text: '픽업번호 : '),
            TextSpan(text: '100', style: LayerPopup.strong),
            TextSpan(text: '번입니다. 👨‍👩‍👧 가족'),
          ],
        ),
      ),
    );
    expect(tester.getSemantics(find.byType(RichText)).label, text);
    // 시험과 도구가 찾는 글도 원래 글이다.
    expect(find.text(text), findsOneWidget);
    await _show(tester, const KeepWordsText('28곳', semanticsLabel: '찜 28'));
    expect(tester.getSemantics(find.byType(RichText)).label, '찜 28');
    handle.dispose();
  });

  test('굵기가 바뀌는 자리도 잇고 이모지 · 합쳐진 글자 · 영문은 나누지 않는다', () {
    String plain(InlineSpan s) =>
        s.toPlainText(includeSemanticsLabels: false).replaceAll(_joiner, '|');
    expect(
      plain(
        keepWords(
          const TextSpan(
            children: [
              TextSpan(text: '총 '),
              TextSpan(text: '100', style: LayerPopup.strong),
              TextSpan(text: '번 끝'),
            ],
          ),
        ),
      ),
      '총 100|번 끝',
    );
    expect(
      plain(keepWords(const TextSpan(text: '👨‍👩‍👧👍🏽좋아'))),
      '👨‍👩‍👧|👍🏽|좋|아',
    );
    // 자모로 나뉜 「가」 · 「각」.
    expect(
      plain(keepWords(const TextSpan(text: '\u1100\u1161\u1100\u1161\u11A8'))),
      '\u1100\u1161|\u1100\u1161\u11A8',
    );
    expect(
      plain(keepWords(const TextSpan(text: 'a-b@c.com\n가'))),
      'a-b@c.com\n가',
    );
    final tap = TapGestureRecognizer();
    addTearDown(tap.dispose);
    final link = TextSpan(text: '약관 보기', recognizer: tap);
    expect(keepWords(link), same(link));
  });

  testWidgets('두 줄 말줄임이 그대로 된다', (tester) async {
    await _show(
      tester,
      width: 110,
      const KeepWordsText(
        '아메리카노 신촌점 플래그십 스토어 별관 지하 일층',
        style: AppText.itemName,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
    final p = _paragraph(tester);
    expect(p.didExceedMaxLines, isTrue);
    expect(p.size.height, 46);
  });

  testWidgets('고객 앱이 쓰는 기존 버튼에는 적용하지 않는다', (tester) async {
    await _show(
      tester,
      Column(
        children: [
          AppButton('확인', onTap: () {}),
          AppButton.outline('취소', onTap: () {}),
        ],
      ),
    );
    expect(find.byType(KeepWordsText), findsNothing);
  });
}
