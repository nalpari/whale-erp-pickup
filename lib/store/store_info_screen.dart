import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/api_client.dart';
import '../navigation/app_nav.dart';
import '../navigation/screen_frame.dart';
import '../navigation/screens.dart';
import '../widgets/app_theme.dart';
import '../widgets/buttons.dart';
import '../widgets/format.dart';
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
Future<void> _openMap(StoreInfo i) async {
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
    final holiday = holidayText(i.hours);
    final hasMap = i.latitude != null && i.longitude != null;
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.side, 20, AppSpace.side, 40),
      children: [
        Text(i.name, style: AppText.section),
        _Row('대표자명', i.ceoName),
        _Row('사업자번호', i.bizNumber),
        if (i.address != null) ...[
          _Row('매장위치', i.address),
          if (hasMap) ...[
            const SizedBox(height: 10),
            AppButton.outline(
              '지도보기',
              icon: Icons.map_outlined,
              onTap: () => _openMap(i),
            ),
          ],
        ],
        if (i.phone != null)
          _Row(
            '매장전화',
            phone(i.phone!),
            onTap: () => _open(Uri(scheme: 'tel', path: i.phone)),
          ),
        if (hours.isNotEmpty) _Row('영업시간', hours.join('\n')),
        if (breaks.isNotEmpty) _Row('브레이크 타임', breaks.join('\n')),
        _Row('휴무일', holiday),
        if (i.introduction != null || i.notice != null)
          _Group('매장소개/공지', [
            if (i.introduction != null)
              Text(i.introduction!, style: AppText.body),
            if (i.notice != null) ...[
              if (i.introduction != null) const SizedBox(height: 16),
              const Row(
                children: [
                  Icon(
                    Icons.notifications_none,
                    size: 20,
                    color: AppColors.ink,
                  ),
                  SizedBox(width: 6),
                  Text('공지사항', style: AppText.strong),
                ],
              ),
              const SizedBox(height: 6),
              Text(i.notice!.content, style: AppText.body),
            ],
          ]),
        if (i.amenities.isNotEmpty)
          _Group('편의시설 및 서비스', [
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                for (final a in i.amenities) Text(a, style: AppText.body),
              ],
            ),
          ]),
        if (i.snsUrl != null)
          _Group('SNS', [
            InkWell(
              onTap: () {
                final u = _snsUri(i.snsUrl!);
                u == null ? appNav.toast('열 수 없는 주소입니다.') : _open(u);
              },
              child: Row(
                children: [
                  const Icon(Icons.camera_alt_outlined, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text(i.snsUrl!, style: AppText.body)),
                ],
              ),
            ),
          ]),
      ],
    );
  }
}

/// 사업자정보 표의 한 줄 — 값이 없으면 표시하지 않는다.
class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.onTap});

  final String label;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final v = value;
    if (v == null) return const SizedBox.shrink();
    final text = Text(
      v,
      style: onTap == null
          ? AppText.body
          : AppText.body.copyWith(decoration: TextDecoration.underline),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.strong),
          const SizedBox(height: 2),
          if (onTap == null) text else InkWell(onTap: onTap, child: text),
        ],
      ),
    );
  }
}

/// 표 아래 묶음 — 제목과 구분선(SIF-06).
class _Group extends StatelessWidget {
  const _Group(this.title, this.children);

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 36),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.section),
        const Divider(height: 24, color: AppColors.tabLine),
        ...children,
      ],
    ),
  );
}
