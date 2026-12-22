import 'package:flutter/material.dart';

// 기본 설정만 들어간 상태다. 화면은 명세 보관소 whale-erp-pickup 기준으로 Flutter 로 만든다(docs/progress.md).
void main() {
  runApp(const PickupApp());
}

class PickupApp extends StatelessWidget {
  const PickupApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: '웨일ERP 픽업',
      debugShowCheckedModeBanner: false,
      home: Scaffold(body: Center(child: Text('웨일ERP 픽업'))),
    );
  }
}
