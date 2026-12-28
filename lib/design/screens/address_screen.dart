import 'package:flutter/material.dart';

import '../../navigation/app_nav.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/keep_words.dart';
import '../../widgets/motion.dart';
import '../../widgets/top_nav.dart';
import '../sample_stores.dart';
import '../store_filter.dart';
import '../store_parts.dart';

/// 주소검색 풀팝업(Figma 14:2282). 동작과 문구는 명세(F-LOCSET)를 따른다.
/// 결과를 누르면 그 주소를 돌려주고 닫힌다. X 나 뒤로가기로 닫으면 null 이다.
class AddressSampleScreen extends StatefulWidget {
  const AddressSampleScreen({super.key, this.query = ''});

  /// 있으면 결과가 보이는 상태로 연다.
  final String query;

  @override
  State<AddressSampleScreen> createState() => _AddressSampleScreenState();
}

class _AddressSampleScreenState extends State<AddressSampleScreen> {
  static const _examples = [
    ('도로명 + 건물번호', '판교역로146번길 20'),
    ('지역명 + 번지', '백현동 541'),
    ('지역명 + 건물명', '판교 현대백화점'),
  ];

  late final _input = TextEditingController(text: widget.query);
  final _scroll = ScrollController();

  /// 찾은 검색어. 입력 중인 글자와 다를 수 있다.
  late String _query = widget.query;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _find(String query) {
    setState(() => _query = query.trim());
    _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) => SampleFrame(
    header: TopNav(title: '주소검색', onClose: appNav.back),
    controller: _scroll,
    sections: [
      StoreSection(
        top: false,
        border: false,
        children: [
          SearchInput(
            controller: _input,
            label: '주소 검색어',
            hint: '도로명, 지번, 건물명으로 찾습니다.',
            outlined: true,
            autofocus: widget.query.isEmpty,
            onSearch: () => _find(_input.text),
            // 모두 지우면 검색 예시로 돌아간다.
            onChanged: (text) {
              if (text.isEmpty) _find('');
            },
          ),
        ],
      ),
      StoreSection(
        top: false,
        border: false,
        bottom: 32,
        children: _query.isEmpty ? _guide() : _results(),
      ),
    ],
  );

  List<Widget> _guide() => [
    Semantics(header: true, child: const LinedTitle(TextSpan(text: '검색 예시'))),
    for (final (i, (title, example)) in _examples.indexed)
      MergeSemantics(
        child: _Row(title, '예: $example', last: i == _examples.length - 1),
      ),
  ];

  List<Widget> _results() {
    final found = findAddresses(_query);
    return [
      ResultCount(found.length, '건'),
      if (found.isEmpty) ...[
        const SizedBox(height: 22),
        const EmptyStores(EmptyStores.none),
      ],
      for (final (i, a) in found.indexed)
        Tappable(
          onTap: () => appNav.close(a.address),
          child: _Row(a.name, a.address, last: i == found.length - 1),
        ),
    ];
  }
}

/// 굵은 줄과 회색 줄. 마지막 줄에는 아래 선이 없다.
class _Row extends StatelessWidget {
  const _Row(this.title, this.text, {required this.last});

  final String title;
  final String text;
  final bool last;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(0, 16, 24, 16),
    decoration: BoxDecoration(
      border: last
          ? null
          : const Border(bottom: BorderSide(color: AppColors.rowLine)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KeepWordsText(title, style: AppText.itemName),
        KeepWordsText(text, style: AppText.itemSub),
      ],
    ),
  );
}
