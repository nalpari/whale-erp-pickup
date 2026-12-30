import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/api_client.dart';
import '../navigation/app_nav.dart';
import '../navigation/screen_frame.dart';
import '../navigation/screens.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_theme.dart';
import '../widgets/format.dart';
import '../widgets/keep_words.dart';
import '../widgets/motion.dart';
import '../widgets/store_list.dart' show InfoButton;
import 'hours_text.dart';
import 'store_models.dart';
import 'store_widgets.dart';

/// 점포 정보(F-STRDTL · PL-STRINF) — 사업자정보 표, 소개 · 공지, 편의시설, SNS. 빈 값은 줄을 숨긴다(SIF-05).
class StoreInfoScreen extends StatefulWidget {
  const StoreInfoScreen(this.args, {super.key});

  final StoreArgs args;

  @override
  State<StoreInfoScreen> createState() => _StoreInfoScreenState();
}

class _StoreInfoScreenState extends State<StoreInfoScreen> {
  StoreInfo? _info;
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final info = await StoreApi.info(widget.args.storeId);
      if (mounted) setState(() => _info = info);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) => ScreenFrame(
    screen: AppScreen.storeInfo,
    background: Colors.white,
    child: Loading<StoreInfo>(
      data: _info,
      error: _error,
      onRetry: () {
        setState(() => _error = null);
        _load();
      },
      builder: (i) => _InfoBody(i),
    ),
  );
}

/// 앱 밖으로 연다. 열지 못하면 알린다.
Future<void> _open(Uri uri) async {
  final ok = await launchUrl(
    uri,
    mode: LaunchMode.externalApplication,
  ).catchError(_launchFailed);
  if (!ok) appNav.toast('열 수 있는 앱이 없습니다.');
}

bool _launchFailed(Object e) {
  debugPrint('launchUrl: $e');
  return false;
}

/// SNS 주소. 점포가 넣는 값이라 웹 주소(http · https)만 연다. 스킴이 없으면(instagram.com/…) https 로 본다.
Uri? _snsUri(String url) {
  final u = Uri.tryParse(url.contains('://') ? url : 'https://$url');
  return u != null &&
          (u.isScheme('http') || u.isScheme('https')) &&
          u.host.isNotEmpty
      ? u
      : null;
}

/// 카카오맵 앱, 없으면 카카오맵 웹 지도(SIF-03).
Future<void> openStoreMap(StoreInfo i) async {
  final app = Uri.parse('kakaomap://look?p=${i.latitude},${i.longitude}');
  final opened = await launchUrl(
    app,
    mode: LaunchMode.externalApplication,
  ).catchError(_launchFailed);
  if (opened) return;
  await _open(
    Uri.parse(
      'https://map.kakao.com/link/map/${Uri.encodeComponent(i.name)},${i.latitude},${i.longitude}',
    ),
  );
}

class _InfoBody extends StatelessWidget {
  const _InfoBody(this.i);

  final StoreInfo i;

  @override
  Widget build(BuildContext context) {
    final hours = hoursLines(i.hours);
    final breaks = hours.isEmpty
        ? const <String>[]
        : breakLines(i.weekdayBreak, i.weekendBreak);
    final hasMap = i.latitude != null && i.longitude != null;
    final phoneText = i.phone == null ? null : phone(i.phone!);
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.edge, 15, AppSpace.edge, 30),
      children: [
        Semantics(
          header: true,
          child: KeepWordsText(i.name, style: AppText.nameLarge),
        ),
        const SizedBox(height: 13),
        if (i.ceoName case final v?) _Row('대표자명', [v]),
        if (i.bizNumber case final v?) _Row('사업자번호', [v]),
        if (i.address case final address?) ...[
          _Row('매장위치', [address]),
          if (hasMap)
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 10),
              child: InfoButton(
                'map_fold',
                '지도보기',
                iconSize: 17,
                iconColor: null,
                onTap: () => openStoreMap(i),
              ),
            ),
        ],
        if (phoneText != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Tappable(
              onTap: () => _open(Uri(scheme: 'tel', path: i.phone)),
              label: '매장전화 $phoneText, 전화 걸기',
              child: _Row('매장전화', [phoneText], link: true),
            ),
          ),
        if (hours.isNotEmpty) _Row('영업시간', hours),
        if (breaks.isNotEmpty) _Row('브레이크 타임', breaks),
        if (holidayText(i.hours) case final off?) _Row('휴무일', [off]),
        ..._groups(),
      ],
    );
  }

  /// 소개와 공지 · 편의시설 · SNS. 보일 것이 있는 묶음만 이 순서로 보인다(SIF-06).
  List<Widget> _groups() {
    final intro = i.introduction;
    final notice = i.notice?.content;
    final sns = i.snsUrl;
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
      if (i.amenities.isNotEmpty) ...[
        SizedBox(height: talk ? 30 : 24),
        const _GroupTitle('편의시설 및 서비스'),
        const SizedBox(height: 18),
        Wrap(
          spacing: 12,
          children: [for (final name in i.amenities) _Medium(name)],
        ),
      ],
      if (sns != null) ...[
        SizedBox(
          height: i.amenities.isNotEmpty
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
            onTap: () {
              final u = _snsUri(sns);
              u == null ? appNav.toast('열 수 없는 주소입니다.') : _open(u);
            },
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

/// 사업자정보 표의 이름과 값 한 줄. 위아래 6 까지 자리를 차지해 전화 줄의 누르는 칸이 44 를 넘는다.
class _Row extends StatelessWidget {
  const _Row(this.name, this.values, {this.link = false});

  final String name;
  final List<String> values;
  final bool link;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: AppText.itemName),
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
