import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pickup/design/sample_member.dart';
import 'package:pickup/design/screens/home_screen.dart';
import 'package:pickup/design/screens/home_tabs.dart';
import 'package:pickup/design/screens/my_page_screen.dart';
import 'package:pickup/design/screens/orders_screen.dart';
import 'package:pickup/design/screens/search_screen.dart';
import 'package:pickup/navigation/app_nav.dart';
import 'package:pickup/navigation/screens.dart';
import 'package:pickup/widgets/app_icon.dart';
import 'package:pickup/widgets/app_theme.dart';
import 'package:pickup/widgets/bottom_nav.dart';
import 'package:pickup/widgets/layer_popup.dart';
import 'package:pickup/widgets/member_card.dart';
import 'package:pickup/widgets/menu_row.dart';
import 'package:pickup/widgets/motion.dart';
import 'package:pickup/widgets/top_nav.dart';

const _list = Text('목록');
const _tabs = HomeSampleTabs(tab: SampleTab.myPage);

/// 가이드처럼 목록 위에 [screen] 을 연다.
Future<void> _open(
  WidgetTester tester,
  Widget screen, {
  Size size = const Size(375, 812),
  double text = 1,
}) async {
  await tester.runAsync(() async {
    final font = FontLoader(AppText.family);
    for (final w in ['Regular', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/Pretendard-$w.otf'));
    }
    await font.load();
  });
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  appNav.builder = (screen, args) =>
      screen == AppScreen.home ? _list : args! as Widget;
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      navigatorKey: appNav.navigatorKey,
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(text)),
        child: app!,
      ),
      onGenerateRoute: (_) => null,
      onGenerateInitialRoutes: (_) => appNav.initialRoutes(AppScreen.home),
    ),
  );
  appNav.push<void>(
    AppScreen.search,
    args: BackScope(screen: AppScreen.search, child: screen),
  );
  await tester.pumpAndSettle();
}

/// 붙임 문자를 뺀 글로 찾는다.
Finder _text(String text) => find.byWidgetPredicate(
  (w) =>
      w is Text &&
      (w.data ?? w.textSpan!.toPlainText(includeSemanticsLabels: false))
              .replaceAll('\u2060', '') ==
          text,
);

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(_text(text).last);
  await tester.pumpAndSettle();
}

int _menu(WidgetTester tester) =>
    tester.widget<BottomNav>(find.byType(BottomNav)).index;

void main() {
  testWidgets('시안과 자리가 같다', (tester) async {
    await _open(tester, _tabs);
    // 시안의 자리에서 가짜 상태바 54 를 뺀 값이다. 카드 오른쪽은 아래 선의 끝에 맞춘다.
    final card = tester.getRect(find.byType(MemberCard));
    expect(card, const Rect.fromLTRB(22, 64, 353, 64 + 147));
    final person = tester.getRect(
      find.descendant(
        of: find.byType(MemberCard),
        matching: find.byType(AppIcon),
      ),
    );
    expect(person, const Rect.fromLTWH(22 + 24 + 7, 64 + 46 + 7, 32, 32));
    // 글자 위 여백을 뺀 시안의 첫 줄 자리.
    final hello = tester.getRect(_text('홍길동님 반갑습니다'));
    expect(hello.left, 22 + 24 + 60);
    expect(hello.top, 64 + 46 - 7);

    final rows = find.byType(MenuRow);
    expect(
      [for (var i = 0; i < 5; i++) tester.getRect(rows.at(i)).top - 64],
      [147, 227, 299, 371, 443],
    );
    // 「약관 및 정책」은 이 시안에 없는 줄이라 아래 줄이 72 씩 내려간다.
    // 시안의 글자 가운데. 로그아웃도 보이는 자리는 시안과 같다.
    for (final (name, y) in [
      ('내정보 수정 / 탈퇴', 147 + 44),
      ('환경설정', 227 + 36),
      ('약관 및 정책', 299 + 36),
      ('버전정보', 371 + 36),
      ('2.116.0', 371 + 36),
      ('로그아웃', 443 + 29.5),
    ]) {
      expect(
        tester.getRect(_text(name)).center.dy - 64,
        closeTo(y, 0.6),
        reason: name,
      );
    }
    // 좌우 여백은 가이드 값이다(시안은 왼쪽 26, 값의 오른쪽 26).
    expect(tester.getRect(_text('로그아웃')).left, 22);
    expect(tester.getRect(_text('2.116.0')).right, 353);
  });

  testWidgets('머리줄 아래 선은 스크롤해도 없고 다른 탭에는 그대로 있다', (tester) async {
    // 머리줄과 본문을 나누는 선. 머리줄을 감싼 상자의 아래 테두리다.
    BoxBorder? line() => tester
        .widgetList<Container>(
          find.ancestor(
            of: find.byType(TopNav),
            matching: find.byType(Container),
          ),
        )
        .map((c) => c.decoration)
        .whereType<BoxDecoration>()
        .single
        .border;
    await _open(tester, _tabs, size: const Size(375, 400));
    expect(line(), isNull);
    final top = tester.getTopLeft(find.byType(MemberCard)).dy;
    await tester.drag(find.byType(MemberCard), const Offset(0, -120));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(MemberCard)).dy, lessThan(top));
    expect(line(), isNull);
    await _tap(tester, '주문내역');
    expect(line(), const Border(bottom: BorderSide(color: AppColors.page)));
  });

  testWidgets('줄은 화면 너비가 모두 눌리고 버전정보는 눌리지 않는다', (tester) async {
    await _open(tester, _tabs);
    final taps = find.descendant(
      of: find.byType(MenuRow),
      matching: find.byType(Tappable),
    );
    expect(taps, findsNWidgets(4));
    for (var i = 0; i < 4; i++) {
      expect(tester.getSize(taps.at(i)).width, 375);
      expect(tester.getSize(taps.at(i)).height, greaterThanOrEqualTo(44));
    }
    expect(
      find.descendant(
        of: find.widgetWithText(MenuRow, '2.116.0'),
        matching: find.byType(Tappable),
      ),
      findsNothing,
    );
  });

  testWidgets('탭 첫 화면이라 뒤로가기가 없고 시안에 숨긴 줄은 보이지 않는다', (tester) async {
    await _open(tester, _tabs);
    expect(tester.widget<TopNav>(find.byType(TopNav)).onBack, isNull);
    expect(_menu(tester), 3);
    for (final name in ['구매후기 관리', '결제수단 관리', 'WHALE 포인트']) {
      expect(_text(name), findsNothing);
    }
  });

  testWidgets('하단 메뉴로 오가고 사이의 화면은 보이지 않는다', (tester) async {
    await _open(tester, const HomeSampleTabs());
    await tester.tap(_text('마이페이지'));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(_text('즐겨찾기'), findsNothing);
      expect(find.byType(OrdersSampleScreen), findsNothing);
    }
    await tester.pumpAndSettle();
    expect(find.byType(MyPageSampleScreen), findsOneWidget);
    expect(_menu(tester), 3);
    await _tap(tester, '주문내역');
    expect(find.byType(MyPageSampleScreen), findsNothing);
    expect(_menu(tester), 2);
  });

  testWidgets('검색하기의 하단 메뉴로도 온다', (tester) async {
    await _open(tester, const SearchSampleScreen(query: '아메리카노'));
    await _tap(tester, '마이페이지');
    expect(find.byType(SearchSampleScreen), findsNothing);
    expect(find.byType(MyPageSampleScreen), findsOneWidget);
    expect(_menu(tester), 3);
  });

  testWidgets('로그아웃은 확인받고, 취소하면 그대로 있다', (tester) async {
    await _open(tester, _tabs);
    // 취소 버튼 · 뒤로가기 · 어둠.
    for (final close in <Future<void> Function()>[
      () => _tap(tester, '취소'),
      () async => tester.binding.handlePopRoute(),
      () => tester.tapAt(const Offset(10, 10)),
    ]) {
      await _tap(tester, '로그아웃');
      expect(find.byType(LayerPopup), findsOneWidget);
      expect(_text('로그아웃하시겠습니까?'), findsOneWidget);
      await close();
      await tester.pumpAndSettle();
      expect(find.byType(LayerPopup), findsNothing);
      expect(find.byType(MyPageSampleScreen), findsOneWidget);
    }
  });

  testWidgets('로그아웃을 확인하면 이동 기록을 비우고 홈으로 간다', (tester) async {
    await _open(tester, _tabs);
    await _tap(tester, '로그아웃');
    await _tap(tester, '확인');
    expect(find.byType(LayerPopup), findsNothing);
    expect(find.byType(HomeSampleScreen), findsOneWidget);
    expect(_menu(tester), 0);
    expect(appNav.navigatorKey.currentState!.canPop(), isFalse);
    // 뒤로가기는 마이페이지가 아니라 가이드 목록으로 간다.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(MyPageSampleScreen, skipOffstage: false), findsNothing);
    expect(find.byWidget(_list), findsOneWidget);
  });

  testWidgets('이름과 이메일이 길거나 글자가 커도 카드 안에 모두 보인다', (tester) async {
    const long = SampleMember(
      name: '김수한무거북이와두루미삼천갑자동방삭치치카포사리사리센타',
      email: 'a.very.long.email.address.for.testing@pickup-order.example.com',
    );
    for (final width in [320.0, 375.0]) {
      for (final text in [1.0, 1.3, 2.0, 3.0]) {
        for (final member in [const SampleMember(), long]) {
          await _open(
            tester,
            MyPageSampleScreen(member: member),
            size: Size(width, 700),
            text: text,
          );
          expect(tester.takeException(), isNull);
          final card = tester.getRect(find.byType(MemberCard));
          for (final line in [
            '${member.name}님 반갑습니다',
            member.email,
            member.phone,
          ]) {
            final at = tester.getRect(_text(line));
            expect(at.right, lessThanOrEqualTo(card.right - 24));
            expect(at.bottom, lessThanOrEqualTo(card.bottom - 24));
            expect(
              tester
                  .renderObject<RenderParagraph>(
                    find.descendant(
                      of: _text(line),
                      matching: find.byType(RichText),
                    ),
                  )
                  .didExceedMaxLines,
              isFalse,
            );
          }
          await tester.ensureVisible(_text('로그아웃'));
          await tester.pumpAndSettle();
          await _tap(tester, '로그아웃');
          expect(find.byType(LayerPopup), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      }
    }
  });
}
