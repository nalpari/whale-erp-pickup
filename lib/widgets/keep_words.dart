import 'package:flutter/widgets.dart';

/// 한글이 글자가 아니라 띄어쓰기 단위로 줄이 바뀌는 [Text]. 웹의 `word-break: keep-all` 과 같다.
/// 한 단어가 칸보다 길 때만 단어 안에서 바뀐다.
class KeepWordsText extends StatelessWidget {
  const KeepWordsText(
    String this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.semanticsLabel,
  }) : span = null;

  const KeepWordsText.rich(
    InlineSpan this.span, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.semanticsLabel,
  }) : text = null;

  final String? text;
  final InlineSpan? span;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) => Text.rich(
    keepWords(span ?? TextSpan(text: text)),
    style: style,
    textAlign: textAlign,
    maxLines: maxLines,
    overflow: overflow,
    semanticsLabel: semanticsLabel,
  );
}

/// 보이지 않는 붙임 문자(U+2060). 이 자리에서는 줄이 바뀌지 않는다.
/// 자간이 붙으면 글이 좁아지므로 0 으로 하고, 낭독기는 읽지 않는다.
const _joiner = TextSpan(
  text: '\u2060',
  semanticsLabel: '',
  style: TextStyle(letterSpacing: 0),
);

final _gap = RegExp(r'^[\s\u200B]+$');

/// 단어 안의 글자 사이에 붙임 문자를 넣는다. 색이나 굵기가 단어 중간에서 바뀌어도 이어진다.
/// 누르는 동작이나 낭독기 이름이 따로 있는 조각은 그대로 유지한다.
InlineSpan keepWords(InlineSpan span) => _Joining().visit(span);

class _Joining {
  /// 바로 앞 글자 묶음. 처음이거나 글자가 아닌 것 다음이면 null 이다.
  String? _before;

  InlineSpan visit(InlineSpan span) {
    if (span is! TextSpan ||
        span.recognizer != null ||
        span.semanticsLabel != null) {
      _before = null;
      return span;
    }
    return TextSpan(
      style: span.style,
      locale: span.locale,
      spellOut: span.spellOut,
      mouseCursor: span.mouseCursor,
      onEnter: span.onEnter,
      onExit: span.onExit,
      children: [
        if (span.text case final text?) ..._join(text),
        for (final child in span.children ?? const <InlineSpan>[]) visit(child),
      ],
    );
  }

  List<InlineSpan> _join(String text) {
    final out = <InlineSpan>[];
    final run = StringBuffer();
    void flush() {
      if (run.isEmpty) return;
      out.add(TextSpan(text: run.toString()));
      run.clear();
    }

    // 이모지와 합쳐진 글자가 깨지지 않게 글자 묶음 단위로 본다.
    for (final char in text.characters) {
      if (_sticks(_before, char)) {
        flush();
        out.add(_joiner);
      }
      run.write(char);
      _before = char;
    }
    flush();
    return out;
  }

  /// 영문 · 숫자끼리는 원래 단어 단위로 바뀌므로 건너뛰어 글자 간격(커닝)을 지킨다.
  static bool _sticks(String? a, String b) =>
      a != null &&
      !_gap.hasMatch(a) &&
      !_gap.hasMatch(b) &&
      !(_ascii(a) && _ascii(b));

  static bool _ascii(String s) => s.codeUnits.every((c) => c < 128);
}
