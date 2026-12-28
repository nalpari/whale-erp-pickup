import 'package:flutter/material.dart';

import '../../navigation/app_nav.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_theme.dart';
import '../../widgets/keep_words.dart';
import '../../widgets/motion.dart';
import '../../widgets/top_nav.dart';
import '../sample_info.dart';
import '../store_parts.dart';

/// 매장정보(Figma 18:1826). 모양은 시안, 동작과 문구는 명세(F-STRDTL · PL-STRINF)를 따른다.
/// 지도 · 전화 · SNS 는 누르는 느낌만 주고 앱 밖으로 나가지 않는다.
class StoreInfoSampleScreen extends StatelessWidget {
  const StoreInfoSampleScreen({super.key, this.info = const SampleStoreInfo()});

  final SampleStoreInfo info;

  @override
  Widget build(BuildContext context) => SampleFrame(
    header: TopNav(title: '매장정보', onBack: appNav.back),
    sections: [
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 15, 22, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: KeepWordsText(
                info.name,
                style: AppText.popupTitle.copyWith(color: AppColors.ink),
              ),
            ),
            const SizedBox(height: 13),
            if (info.owner case final owner?) _Row('대표자명', [owner]),
            if (info.businessNumber case final number?) _Row('사업자번호', [number]),
            if (info.address case final address?) ...[
              _Row('매장위치', [address]),
              const Padding(
                padding: EdgeInsets.only(top: 8, bottom: 10),
                child: InfoButton(
                  'map_fold',
                  '지도보기',
                  iconSize: 17,
                  iconColor: null,
                  onTap: noop,
                ),
              ),
            ],
            if (info.phone case final phone?)
              Align(
                alignment: Alignment.centerLeft,
                child: Tappable(
                  onTap: noop,
                  label: '매장전화 $phone, 전화 걸기',
                  child: _Row('매장전화', [phone], link: true),
                ),
              ),
            if (info.hours.isNotEmpty) ...[
              _Row('영업시간', info.hours),
              if (info.breaks.isNotEmpty) _Row('브레이크 타임', info.breaks),
              _Row('휴무일', [info.closedDays]),
            ],
            ..._groups(),
          ],
        ),
      ),
    ],
  );

  /// 소개와 공지 · 편의시설 · SNS. 보일 것이 있는 묶음만 이 순서로 둔다(SIF-06).
  List<Widget> _groups() {
    final intro = info.intro;
    final notice = info.notice;
    final sns = info.sns;
    final talk = intro != null || notice != null;
    return [
      if (talk) ...[
        const SizedBox(height: 24),
        const _GroupTitle('매장소개/공지'),
        const SizedBox(height: 18),
        if (intro != null) KeepWordsText(intro, style: AppText.item),
        if (intro != null && notice != null) const SizedBox(height: 25),
        if (notice != null) ...[
          const Row(
            children: [
              _LineIcon('bell'),
              SizedBox(width: 5),
              Expanded(child: _Medium('공지사항')),
            ],
          ),
          const SizedBox(height: 11),
          KeepWordsText(
            notice,
            style: AppText.itemSub.copyWith(color: AppColors.ink),
          ),
        ],
      ],
      if (info.amenities.isNotEmpty) ...[
        SizedBox(height: talk ? 30 : 24),
        const _GroupTitle('편의시설 및 서비스'),
        const SizedBox(height: 18),
        Wrap(
          spacing: 12,
          children: [for (final name in info.amenities) _Medium(name)],
        ),
      ],
      if (sns != null) ...[
        SizedBox(
          height: info.amenities.isNotEmpty
              ? 18
              : talk
              ? 30
              : 24,
        ),
        const _GroupTitle('SNS'),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: Tappable(
            onTap: noop,
            label: 'SNS $sns, 브라우저로 열기',
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _LineIcon('instagram'),
                  const SizedBox(width: 6),
                  Flexible(child: Text(sns, style: AppText.item)),
                ],
              ),
            ),
          ),
        ),
      ],
    ];
  }
}

/// 이름과 값 한 줄. 위아래 8 까지 자리를 차지해 전화 줄의 누르는 칸이 44 를 넘는다.
class _Row extends StatelessWidget {
  const _Row(this.name, this.values, {this.link = false});

  final String name;
  final List<String> values;
  final bool link;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 값과의 간격이 시안(글자 사이 10)과 같게 줄 높이를 19 로 줄인다.
        Text(name, style: AppText.itemName.copyWith(height: 19 / 15)),
        KeepWordsText(
          values.join('\n'),
          style: link
              ? AppText.item.copyWith(
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.ink,
                  decorationThickness: 0.6,
                )
              : AppText.item,
        ),
      ],
    ),
  );
}

/// 아래에 선이 있는 묶음 제목.
class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.only(bottom: 7),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.soft)),
    ),
    child: Semantics(
      header: true,
      child: KeepWordsText(text, style: AppText.headline),
    ),
  );
}

class _Medium extends StatelessWidget {
  const _Medium(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => KeepWordsText(
    text,
    style: AppText.item.copyWith(fontWeight: FontWeight.w500),
  );
}

/// 시안 원본 색의 아이콘. 선이 굵어 그림이 칸 밖으로 1 나가므로 그만큼 왼쪽으로 옮긴다.
class _LineIcon extends StatelessWidget {
  const _LineIcon(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Transform.translate(
    offset: const Offset(-1, 0),
    child: AppIcon(name, size: 22),
  );
}
