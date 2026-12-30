import 'dart:ui';

/// 절대 좌표 명령(M · L · H · V · C · Z)만 쓰는 SVG 경로를 읽는다.
Path svgPath(String d) {
  final path = Path();
  final tokens = RegExp(r'[MLHVCZ]|-?\d*\.?\d+(?:e-?\d+)?')
      .allMatches(d)
      .map((m) => m[0]!)
      .toList();
  var i = 0, x = 0.0, y = 0.0;
  var command = '';
  double next() => double.parse(tokens[i++]);
  while (i < tokens.length) {
    if (RegExp('[A-Z]').hasMatch(tokens[i])) command = tokens[i++];
    switch (command) {
      case 'M':
        path.moveTo(x = next(), y = next());
        command = 'L';
      case 'L':
        path.lineTo(x = next(), y = next());
      case 'H':
        path.lineTo(x = next(), y);
      case 'V':
        path.lineTo(x, y = next());
      case 'C':
        path.cubicTo(next(), next(), next(), next(), x = next(), y = next());
      case 'Z':
        path.close();
    }
  }
  return path;
}
