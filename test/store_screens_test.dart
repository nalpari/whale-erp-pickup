import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pickup/api/api_client.dart';
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/widgets/layer_sheet.dart';
import 'package:pickup/widgets/motion.dart';
import 'package:pickup/navigation/screens.dart';
import 'package:pickup/widgets/count_stepper.dart';
import 'package:pickup/widgets/store_list.dart' show InfoButton;
import 'package:pickup/widgets/buttons.dart';

import 'app.dart';

Map<String, Object?> _menu(int id, String name, {bool soldOut = false}) => {
  'productId': id,
  'name': name,
  'description': '$name 설명',
  'imageUrl': null,
  'priceAmount': 6000,
  'listPriceAmount': 8600,
  'isSoldOut': soldOut,
  'badges': [
    {'name': '신메뉴', 'color': '#4D4DDC'},
  ],
};

Map<String, Object?> _option(
  int id,
  String name,
  int extra, {
  int? max,
  int? base,
  bool isDefault = false,
  bool soldOut = false,
}) => {
  'productOptionId': id,
  'name': name,
  'extraPriceAmount': extra,
  'maxQuantity': max,
  'defaultQuantity': base,
  'isDefault': isDefault,
  'isSoldOut': soldOut,
};

/// 가짜 서버. 고쳐 쓰는 값은 시험마다 바꾼다.
late Map<String, Object?> _routes;

Map<String, Object?> _base({bool open = true}) => {
  '/pickup/stores/1': {
    'storeId': 1,
    'name': '힘이나는커피생활 무교점',
    'introduction': '스페셜티 커피',
    'notice': {
      'content': '이번 신메뉴는 말차 음료입니다.',
      'startDate': '2026-12-01',
      'endDate': '2026-12-31',
    },
    'images': <Object>[],
    'isOpen': open,
    'orderCount': 34,
    'favoriteCount': 28,
    'isFavorite': false,
  },
  '/pickup/stores/1/menus': {
    'sections': [
      {
        'categoryId': 1,
        'name': '시그니처',
        'menus': [_menu(10, '말차라떼'), _menu(11, '품절라떼', soldOut: true)],
        'groups': [
          {
            'categoryId': 2,
            'name': '커피',
            'menus': [_menu(12, '아메리카노')],
          },
        ],
      },
      {
        'categoryId': 3,
        'name': '논커피',
        'menus': [_menu(13, '레몬에이드')],
        'groups': <Object>[],
      },
      {
        'categoryId': 4,
        'name': '디저트',
        'menus': [for (var i = 0; i < 8; i++) _menu(20 + i, '케이크 $i')],
        'groups': <Object>[],
      },
    ],
    'uncategorized': <Object>[],
  },
  '/pickup/stores/1/menus/10': {
    'productId': 10,
    'name': '말차라떼',
    'description': null,
    'imageUrl': null,
    'badges': <Object>[],
    'priceAmount': 4500,
    'listPriceAmount': null,
    'isSoldOut': false,
    'isOpen': open,
    'optionSets': [
      {
        'name': '음료 온도',
        'isRequired': true,
        'isMultiple': false,
        'options': [_option(1, 'HOT', 0), _option(2, 'ICE', 300)],
      },
      {
        'name': '추가 선택',
        'isRequired': false,
        'isMultiple': true,
        'options': [
          _option(3, '샷 추가', 500, max: 5, base: 2, isDefault: true),
          _option(4, '오트밀크로 변경', 500, soldOut: true),
        ],
      },
    ],
  },
  '/pickup/stores/1/info': {
    'storeId': 1,
    'name': '힘이나는커피생활 무교점',
    'bizCeoName': '대표',
    'bizRegistrationNumber': '1005004111',
    'address': '서울 성북구 월계로 52',
    'latitude': 37.6,
    'longitude': 127.0,
    'phone': '07012400000',
    'businessHours': [
      for (final d in ['MON', 'TUE', 'WED', 'THU'])
        {
          'dayOfWeek': d,
          'isRegularHoliday': false,
          'openTime': '07:30',
          'closeTime': '21:00',
          'isOpen24Hours': false,
          'closesNextDay': false,
        },
      for (final d in ['FRI', 'SUN'])
        {
          'dayOfWeek': d,
          'isRegularHoliday': true,
          'openTime': null,
          'closeTime': null,
          'isOpen24Hours': false,
          'closesNextDay': false,
        },
    ],
    'breakTimes': {'weekday': null, 'weekend': null},
    'introduction': null,
    'notice': null,
    'amenities': [
      {'value': 'PARKING', 'label': '주차시설'},
    ],
    'snsUrl': null,
  },
};

/// 분류 탭.
Finder _chip(String name) => find.widgetWithText(Tappable, name).first;

/// 분류 탭이 선택됐는지.
bool _on(WidgetTester tester, String name) =>
    tester.widget<Tappable>(_chip(name)).selected ?? false;

/// 화면 밖이면 스크롤해 보이게 한 뒤 누른다.
Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
}

Future<void> _open(WidgetTester tester, AppScreen s, {int? productId}) async {
  // 휴대폰 크기(390 × 844).
  tester.view
    ..physicalSize = const Size(1170, 2532)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  api = ApiClient(
    'http://t',
    client: MockClient((req) async {
      final body = _routes[req.url.path];
      return body == null
          ? http.Response.bytes(
              utf8.encode(jsonEncode({'message': '점포를 찾을 수 없습니다.'})),
              404,
            )
          : http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
    }),
  );
  await tester.pumpWidget(memberApp());
  await tester.pumpAndSettle();
  appNav.push<void>(s, args: (storeId: 1, productId: productId));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => _routes = _base());

  testWidgets('점포 메인: 머리 · 분류 제목 · 일시품절 메뉴는 열리지 않는다', (tester) async {
    await _open(tester, AppScreen.storeMain);
    expect(find.text('힘이나는커피생활 무교점'), findsOneWidget);
    expect(find.text('준비중'), findsNothing);
    expect(find.text('이번 신메뉴는 말차 음료입니다.'), findsOneWidget);
    expect(find.text('커피'), findsOneWidget);
    expect(find.text('시그니처'), findsWidgets);
    expect(find.text('일시품절'), findsOneWidget);
    await tester.tap(find.text('품절라떼'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('옵션 설정'), findsNothing);

    await _tap(tester, find.text('말차라떼'));
    await tester.pumpAndSettle();
    expect(find.text('옵션 설정'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('옵션 설정'), findsNothing);
  });

  testWidgets('점포 메인: 준비중 점포는 이름 옆에 「준비중」, 메뉴가 없으면 안내', (tester) async {
    _routes = _base(open: false);
    _routes['/pickup/stores/1/menus'] = {
      'sections': <Object>[],
      'uncategorized': <Object>[],
    };
    await _open(tester, AppScreen.storeMain);
    expect(find.text('준비중'), findsOneWidget);
    expect(find.text('준비된 메뉴가 없습니다.'), findsOneWidget);
  });

  testWidgets('점포 메인: 없는 점포는 서버 문구를 보이고 다시 불러오기를 표시하지 않는다', (tester) async {
    _routes.remove('/pickup/stores/1');
    await _open(tester, AppScreen.storeMain);
    expect(find.text('점포를 찾을 수 없습니다.'), findsOneWidget);
    expect(find.text('다시 불러오기'), findsNothing);
  });

  testWidgets('점포 메인: 탭을 누르면 그 분류로 옮기고 탭이 바뀐다', (tester) async {
    await _open(tester, AppScreen.storeMain);
    expect(_on(tester, '시그니처'), isTrue);
    await tester.tap(_chip('논커피'));
    await tester.pumpAndSettle();
    expect(_on(tester, '논커피'), isTrue);
    // 분류 제목이 고정된 탭 줄 바로 아래에 온다(SMN-15).
    final tabsBottom = tester.getRect(_chip('논커피')).bottom;
    final title = find.text('논커피').last;
    // 칩 아래 끝에서 탭 줄 아래 끝까지와 제목 위 간격(14)을 더한 자리다.
    expect(tester.getTopLeft(title).dy - tabsBottom, closeTo(22, 1));
    expect(find.text('레몬에이드'), findsOneWidget);
  });

  testWidgets('점포 메인: 「동작 줄이기」면 탭을 누르자마자 그 분류에 있다', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _open(tester, AppScreen.storeMain);
    await tester.pump(AppNav.settle);
    await tester.tap(_chip('논커피'));
    await tester.pump();
    final tabsBottom = tester.getRect(_chip('논커피')).bottom;
    expect(
      tester.getTopLeft(find.text('논커피').last).dy - tabsBottom,
      closeTo(22, 1),
    );
    await tester.pumpAndSettle();
  });

  testWidgets('점포 메인: 준비중이면 사진 위에 「지금은 준비중입니다.」', (tester) async {
    _routes = _base(open: false);
    (_routes['/pickup/stores/1']! as Map)['images'] = [
      {'url': 'https://x/1.jpg'},
    ];
    await _open(tester, AppScreen.storeMain);
    expect(find.text('지금은 준비중입니다.'), findsOneWidget);
    // 띠 위를 눌러도 밑의 사진이 받아 크게 보인다.
    await tester.tap(find.text('지금은 준비중입니다.'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.pump(AppNav.settle);
    _routes = _base();
    await _open(tester, AppScreen.storeMain);
    expect(find.text('지금은 준비중입니다.'), findsNothing);
  });

  testWidgets('점포 메인: [찜]은 낭독기가 켜짐 · 꺼짐으로 읽는다', (tester) async {
    await _open(tester, AppScreen.storeMain);
    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.widgetWithText(InfoButton, '찜')),
      isSemantics(hasToggledState: true, isButton: true),
    );
    handle.dispose();
  });

  for (final screen in [
    AppScreen.storeMain,
    AppScreen.storeInfo,
    AppScreen.menuDetail,
  ]) {
    testWidgets('$screen: 너비 320 · 글자 2배에서도 넘치지 않는다', (tester) async {
      await _open(tester, screen, productId: 10);
      tester.view.physicalSize = const Size(960, 2532);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('메뉴 상세: 아래 버튼은 안전 영역(34) 위 8, 겹치지 않는다', (tester) async {
    tester.view.padding = const FakeViewPadding(bottom: 34 * 3);
    tester.view.viewPadding = const FakeViewPadding(bottom: 34 * 3);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await _open(tester, AppScreen.menuDetail, productId: 10);
    final button = find.ancestor(
      of: find.textContaining('장바구니 담기'),
      matching: find.byType(AppButton),
    );
    expect(844 - tester.getRect(button).bottom, closeTo(34 + 8, 0.5));
  });

  testWidgets('메뉴 상세: 필수를 선택하기 전에는 담기가 꺼지고, 선택하면 금액이 바뀐다', (tester) async {
    await _open(tester, AppScreen.menuDetail, productId: 10);
    expect(find.text('말차라떼'), findsWidgets);
    AppButton add() => tester.widget<AppButton>(
      find.ancestor(
        of: find.textContaining('장바구니 담기'),
        matching: find.byType(AppButton),
      ),
    );
    // 샷은 기본 2개로 선택된 채(금액 0), 오트밀크는 일시품절.
    expect(find.text('4,500원 장바구니 담기'), findsOneWidget);
    expect(add().onTap, isNull);
    expect(find.text('오트밀크로 변경 · 일시품절', skipOffstage: false), findsOneWidget);

    await _tap(tester, find.text('ICE'));
    await tester.pump();
    expect(find.text('4,800원 장바구니 담기'), findsOneWidget);
    expect(add().onTap, isNotNull);

    await _tap(tester, find.bySemanticsLabel('샷 추가 더하기'));
    await _tap(tester, find.bySemanticsLabel('수량 더하기'));
    await tester.pump();
    // (4,500 + 300 + 500) × 2
    expect(find.text('10,600원 장바구니 담기'), findsOneWidget);
    expect(find.text('+0원', skipOffstage: false), findsOneWidget);
  });

  testWidgets('메뉴 상세: 꺼진 −/+ 를 눌러도 옵션 선택이 바뀌지 않는다', (tester) async {
    await _open(tester, AppScreen.menuDetail, productId: 10);
    await tester.scrollUntilVisible(
      find.text('오트밀크로 변경 · 일시품절'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    // 샷 추가는 기본 2개 — − 는 1 까지, 기본 수량이 있어 1 에서 꺼진다. 꺼진 − 를 한 번 더 누른다.
    final minus = find
        .descendant(
          of: find.byWidgetPredicate(
            (w) => w is CountStepper && w.label == '샷 추가',
          ),
          matching: find.byType(Tappable),
        )
        .first;
    // 아래 고정 버튼에 가리지 않게 먼저 보이게 한다.
    await tester.ensureVisible(minus);
    await tester.pumpAndSettle();
    await tester.tap(minus);
    await tester.pump();
    expect(
      tester
          .widget<CountStepper>(
            find.byWidgetPredicate(
              (w) => w is CountStepper && w.label == '샷 추가',
            ),
          )
          .count,
      1,
    );
    await tester.tap(minus, warnIfMissed: false);
    await tester.pump();
    final shot = tester.widget<CountStepper>(
      find.byWidgetPredicate((w) => w is CountStepper && w.label == '샷 추가'),
    );
    expect(shot.count, 1);
    expect(
      // 추가 선택의 첫 체크박스가 샷 추가다.
      tester.widgetList<Checkbox>(find.byType(Checkbox)).first.value,
      isTrue,
    );
  });

  testWidgets('메뉴 상세: 옵션 이름이 길면 줄이 늘어나 잘리지 않는다', (tester) async {
    const long = '아주 진한 에스프레소 샷을 두 번 더 넣고 우유 거품을 많이 올린 옵션';
    final detail =
        _routes['/pickup/stores/1/menus/10']! as Map<String, Object?>;
    final sets = detail['optionSets']! as List;
    (sets.first as Map)['options'] = [
      _option(1, long, 0),
      _option(2, 'ICE', 300),
    ];
    await _open(tester, AppScreen.menuDetail, productId: 10);
    final p = tester.renderObject<RenderParagraph>(find.text(long));
    // 글자가 차지하는 높이만큼 칸이 커야 한다(잘리면 칸이 48 에 머문다).
    expect(
      p.size.height,
      greaterThanOrEqualTo(p.getMaxIntrinsicHeight(p.size.width)),
    );
  });

  testWidgets('메뉴 상세: 준비중 점포는 담기 대신 「준비중」', (tester) async {
    _routes = _base(open: false);
    await _open(tester, AppScreen.menuDetail, productId: 10);
    final button = tester.widget<TextButton>(
      find.ancestor(of: find.text('준비중'), matching: find.byType(TextButton)),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('점포 메인: 스크롤하면 탭이 따라오고, 맨 아래면 마지막 탭이다', (tester) async {
    await _open(tester, AppScreen.storeMain);
    final list = find.byType(CustomScrollView);
    // 40 씩 내리며 논커피 탭이 선택되는 순간을 찾는다.
    for (var i = 0; i < 80 && !_on(tester, '논커피'); i++) {
      await tester.drag(list, const Offset(0, -40));
      await tester.pump();
    }
    expect(_on(tester, '논커피'), isTrue);
    // 그 순간 논커피 분류의 윗변(제목보다 구분선 1 + 여백 22 위)이 탭 줄 아래 끝을 막 넘었다.
    final tabsBottom = tester.getRect(_chip('논커피')).bottom;
    final sectionTop = tester.getTopLeft(find.text('논커피').last).dy - 23;
    expect(sectionTop, inInclusiveRange(tabsBottom - 41, tabsBottom + 1));
    await tester.fling(list, const Offset(0, -3000), 3000);
    await tester.pumpAndSettle();
    expect(_on(tester, '디저트'), isTrue);
  });

  testWidgets('점포 메인: 분류 없이 메뉴만 있으면 탭 없이 한 목록이다(SMN-03)', (tester) async {
    _routes['/pickup/stores/1/menus'] = {
      'sections': <Object>[],
      'uncategorized': [_menu(10, '말차라떼')],
    };
    await _open(tester, AppScreen.storeMain);
    expect(find.bySemanticsLabel('전체 카테고리'), findsNothing);
    expect(find.text('준비된 메뉴가 없습니다.'), findsNothing);
    await _tap(tester, find.text('말차라떼'));
    await tester.pumpAndSettle();
    expect(find.text('옵션 설정'), findsOneWidget);
  });

  testWidgets('점포 메인: 다시 읽기가 실패해도 보던 목록은 유지하고 안내만 한다', (tester) async {
    await _open(tester, AppScreen.storeMain);
    _routes.remove('/pickup/stores/1/menus');
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();
    expect(find.text('말차라떼'), findsOneWidget);
    expect(find.text('점포를 찾을 수 없습니다.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('메뉴 상세: 응답 모양이 틀리면 실패 문구와 다시 불러오기', (tester) async {
    (_routes['/pickup/stores/1/menus/10']! as Map)['priceAmount'] = null;
    await _open(tester, AppScreen.menuDetail, productId: 10);
    // 원인은 오류 보고로 기록된다.
    expect(tester.takeException(), isA<TypeError>());
    expect(find.text(ApiClient.failMessage), findsOneWidget);
    expect(find.text('다시 불러오기'), findsOneWidget);
  });

  testWidgets('메뉴 상세: 일시품절 메뉴는 필수를 선택해도 담기가 꺼진다', (tester) async {
    (_routes['/pickup/stores/1/menus/10']! as Map)['isSoldOut'] = true;
    await _open(tester, AppScreen.menuDetail, productId: 10);
    await _tap(tester, find.text('HOT'));
    await tester.pump();
    final button = tester.widget<TextButton>(
      find.ancestor(of: find.text('일시품절'), matching: find.byType(TextButton)),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('점포 정보: 영업시간 문구 · 전화 표기 · 빈 묶음 숨김', (tester) async {
    await _open(tester, AppScreen.storeInfo);
    // 화면명은 시안대로 「매장정보」.
    expect(find.text('매장정보'), findsOneWidget);
    expect(find.text('월화수목 07:30~21:00'), findsOneWidget);
    expect(find.text('금, 일'), findsOneWidget);
    expect(find.text('070-1240-0000'), findsOneWidget);
    expect(find.text('1005004111'), findsOneWidget);
    expect(find.text('주차시설'), findsOneWidget);
    expect(find.text('매장소개/공지'), findsNothing);
    expect(find.text('SNS'), findsNothing);
    expect(find.text('브레이크 타임'), findsNothing);
  });

  testWidgets('점포 정보: 웹 주소가 아닌 SNS 는 열지 않고 알린다', (tester) async {
    (_routes['/pickup/stores/1/info']! as Map)['snsUrl'] =
        'intent://x#Intent;end';
    await _open(tester, AppScreen.storeInfo);
    await _tap(tester, find.text('intent://x#Intent;end'));
    await tester.pump();
    expect(find.text('열 수 없는 주소입니다.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('점포 메인: 이동 중에 탭을 또 눌러도 끝까지 옮긴다', (tester) async {
    await _open(tester, AppScreen.storeMain);
    final pos = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    final chip = _chip('디저트');
    await tester.tap(chip);
    await tester.pumpAndSettle();
    final target = pos.pixels;
    pos.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(pos.pixels, target);
    expect(_on(tester, '디저트'), isTrue);
  });

  testWidgets('점포 메인: [전체 카테고리]를 연 사이 분류가 바뀌어도 선택한 분류로 간다', (tester) async {
    await _open(tester, AppScreen.storeMain);
    await tester.tap(find.bySemanticsLabel('전체 카테고리'));
    await tester.pumpAndSettle();
    // 시트가 열린 사이 앱 복귀로 다시 읽어 맨 앞에 분류가 하나 생긴다.
    final menus = _routes['/pickup/stores/1/menus']! as Map<String, Object?>;
    _routes['/pickup/stores/1/menus'] = {
      ...menus,
      'sections': [
        {
          'categoryId': 9,
          'name': '신메뉴',
          'menus': [_menu(30, '말차쿠키')],
          'groups': <Object>[],
        },
        ...menus['sections']! as List,
      ],
    };
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(LayerSheet), matching: find.text('디저트')),
    );
    await tester.pumpAndSettle();
    expect(_on(tester, '디저트'), isTrue);
  });

  testWidgets('점포 메인: 첫 읽기 중에 앱에 돌아와도 그 응답을 쓴다', (tester) async {
    tester.view
      ..physicalSize = const Size(1170, 2532)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    var sent = 0;
    final slow = Completer<void>();
    api = ApiClient(
      'http://t',
      client: MockClient((req) async {
        // 아래에 깔린 홈의 점포 목록과 앱을 시작할 때 받는 장바구니는 세지 않는다.
        if (req.url.path.contains('/cart')) return http.Response('{}', 404);
        if (req.url.path == '/pickup/stores') {
          return http.Response('{"items":[],"total":0}', 200);
        }
        // 첫 읽기(머리 · 메뉴)만 성공하고, 그 뒤 요청은 실패한다.
        if (++sent > 2) return http.Response('{}', 500);
        await slow.future;
        return http.Response.bytes(
          utf8.encode(jsonEncode(_routes[req.url.path])),
          200,
        );
      }),
    );
    await tester.pumpWidget(memberApp());
    await tester.pumpAndSettle();
    appNav.push<void>(AppScreen.storeMain, args: (storeId: 1, productId: null));
    await tester.pump();
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    slow.complete();
    await tester.pumpAndSettle();
    expect(sent, 2);
    expect(find.text('말차라떼'), findsOneWidget);
  });

  // 같은 자리에 이어 뜨는 것: 점포 메인 [매장정보] 자리 → 점포 정보의 줄, 점포 정보 ← → 점포 메인 ←.
  for (final still in [false, true]) {
    final mode = still ? '움직임 줄이기' : '움직임';
    testWidgets('$mode: 화면이 열리는 동안 누른 것은 새 화면에 닿지 않는다', (tester) async {
      if (still) {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
      }
      // 누르면 바로 토스트가 뜨는 SNS 줄을 과녁으로 쓴다.
      (_routes['/pickup/stores/1/info']! as Map)['snsUrl'] = 'ftp://x';
      await _open(tester, AppScreen.storeMain);
      // 점포 정보의 SNS 줄 자리를 먼저 알아 둔다.
      await _tap(tester, find.text('매장정보'));
      await tester.pumpAndSettle();
      final map = tester.getCenter(find.text('ftp://x'));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await _tap(tester, find.text('매장정보'));
      // 프레임을 나눠 보내야 그사이 점포 정보 응답이 도착해 SNS 줄이 그려진다.
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      // 움직임이 끝나기 바로 전이라 SNS 줄이 거의 제자리에 와 있다.
      await tester.pump(const Duration(milliseconds: 140));
      await tester.tapAt(map);
      await tester.pump();
      // 토스트는 2초 뒤 사라지므로 누른 바로 뒤에 본다.
      expect(find.text('열 수 없는 주소입니다.'), findsNothing);
      await tester.pumpAndSettle();
      // 다 열린 뒤에는 받는다.
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tapAt(map);
      await tester.pump();
      expect(find.text('열 수 없는 주소입니다.'), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('$mode: ← 를 빠르게 두 번 눌러도 한 화면만 닫힌다', (tester) async {
      if (still) {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
      }
      await _open(tester, AppScreen.storeMain);
      await _tap(tester, find.text('매장정보'));
      await tester.pumpAndSettle();
      // 「동작 줄이기」는 움직임이 없어 열린 뒤 잠깐 기다린다.
      await tester.pump(AppNav.settle);
      final back = tester.getCenter(find.bySemanticsLabel('뒤로가기').last);
      await tester.tapAt(back);
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tapAt(back);
      await tester.pumpAndSettle();
      await tester.pump(AppNav.settle);
      expect(find.textContaining('주문수'), findsOneWidget);
    });

    testWidgets('$mode: 시스템 뒤로를 빠르게 두 번 눌러도 한 화면만 닫힌다', (tester) async {
      if (still) {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
      }
      await _open(tester, AppScreen.storeMain);
      await _tap(tester, find.text('매장정보'));
      await tester.pumpAndSettle();
      await tester.pump(AppNav.settle);
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 150));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.pump(AppNav.settle);
      expect(find.textContaining('주문수'), findsOneWidget);
    });
  }

  testWidgets('뒤로가기를 400ms 간격으로 두 번 누르면 두 화면이 닫힌다', (tester) async {
    await _open(tester, AppScreen.storeMain);
    await _tap(tester, find.text('매장정보'));
    await tester.pumpAndSettle();
    await tester.pump(AppNav.settle);
    await tester.binding.handlePopRoute();
    // 기기처럼 16ms 마다 그린다. 한 번에 400ms 를 넘기면 그사이 프레임이 없다.
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.pump(AppNav.settle);
    expect(find.textContaining('주문수'), findsNothing);
  });

  testWidgets('뒤로 나온 지 350ms 뒤에는 스크롤을 받는다', (tester) async {
    await _open(tester, AppScreen.storeMain);
    await _tap(tester, find.text('매장정보'));
    await tester.pumpAndSettle();
    await tester.pump(AppNav.settle);
    await tester.binding.handlePopRoute();
    // 기기처럼 16ms 마다 그린다. 한 번에 350ms 를 넘기면 그사이 프레임이 없다.
    for (var i = 0; i < 22; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final before = tester.getTopLeft(find.textContaining('주문수')).dy;
    // 점포 정보를 열 때 [매장정보] 가 보이게 내려가 있어 위로 끌어 올린다.
    await tester.dragFrom(const Offset(200, 400), const Offset(0, 200));
    await tester.pump();
    expect(
      tester.getTopLeft(find.textContaining('주문수')).dy,
      greaterThan(before),
    );
    await tester.pumpAndSettle();
  });

  testWidgets('같은 프레임에 두 번 눌러도 점포 정보는 하나만 열린다', (tester) async {
    await _open(tester, AppScreen.storeMain);
    final at = tester.getCenter(find.text('매장정보'));
    await tester.tapAt(at);
    await tester.tapAt(at);
    await tester.pumpAndSettle();
    await tester.pump(AppNav.settle);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.pump(AppNav.settle);
    expect(find.textContaining('주문수'), findsOneWidget);
  });

  testWidgets('[전체 카테고리]를 빠르게 두 번 눌러도 시트는 하나, 줄을 두 번 눌러도 한 번 닫힌다', (
    tester,
  ) async {
    await _open(tester, AppScreen.storeMain);
    final all = tester.getCenter(find.bySemanticsLabel('전체 카테고리'));
    await tester.tapAt(all);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tapAt(all);
    await tester.pumpAndSettle();
    expect(find.byType(LayerSheet), findsOneWidget);
    final item = tester.getCenter(
      find.descendant(of: find.byType(LayerSheet), matching: find.text('논커피')),
    );
    await tester.tapAt(item);
    await tester.pump(const Duration(milliseconds: 150));
    // 닫히는 시트 뒤 같은 자리의 메뉴 줄에 닿지 않는다.
    await tester.tapAt(item);
    await tester.pumpAndSettle();
    expect(find.byType(LayerSheet), findsNothing);
    expect(find.text('옵션 설정'), findsNothing);
  });

  testWidgets('토스트는 키보드 위에 뜬다', (tester) async {
    await _open(tester, AppScreen.storeInfo);
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    await tester.pump();
    appNav.toast('안내');
    await tester.pump();
    await tester.pump(AppMotion.toast);
    expect(tester.getRect(find.text('안내')).bottom, lessThan(844 - 300 - 96));
    await tester.pump(const Duration(seconds: 3));
  });
}
