import 'package:flutter/widgets.dart';

/// 시안의 음료 사진(`assets/design/`). 가이드에서만 쓴다.
class SampleDrink extends StatelessWidget {
  const SampleDrink(this.name, {super.key, this.height = 74});

  final String name;
  final double height;

  @override
  Widget build(BuildContext context) =>
      Center(child: Image.asset('assets/design/$name.png', height: height));
}
