// 공용 위젯 렌더 테스트: StatusBadge, ErrorBox, Poster
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ticket_app/theme.dart';
import 'package:ticket_app/views/widgets/common.dart';

Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: Center(child: child)));

Color? textColor(WidgetTester t, String text) => t.widget<Text>(find.text(text)).style?.color;

void main() {
  group('StatusBadge', () {
    testWidgets('판매 중은 초록 글자', (t) async {
      await t.pumpWidget(wrap(const StatusBadge('ON_SALE')));
      expect(find.text('판매 중'), findsOneWidget);
      expect(textColor(t, '판매 중'), AppColors.ok);
    });
    testWidgets('오픈 예정은 황토색 글자', (t) async {
      await t.pumpWidget(wrap(const StatusBadge('COMING_SOON')));
      expect(find.text('오픈 예정'), findsOneWidget);
      expect(textColor(t, '오픈 예정'), AppColors.soon);
    });
    testWidgets('매진은 회색 글자', (t) async {
      await t.pumpWidget(wrap(const StatusBadge('SOLD_OUT')));
      expect(find.text('매진'), findsOneWidget);
      expect(textColor(t, '매진'), AppColors.off);
    });
    testWidgets('모르는 상태는 코드 그대로 회색으로', (t) async {
      await t.pumpWidget(wrap(const StatusBadge('ENDED')));
      expect(find.text('ENDED'), findsOneWidget);
      expect(textColor(t, 'ENDED'), AppColors.off);
    });
  });

  group('ErrorBox', () {
    testWidgets('메시지만 있으면 다시 시도 버튼이 없다', (t) async {
      await t.pumpWidget(wrap(const ErrorBox('네트워크 연결을 확인해 주세요.')));
      expect(find.text('네트워크 연결을 확인해 주세요.'), findsOneWidget);
      expect(find.text('다시 시도'), findsNothing);
    });
    testWidgets('onRetry 가 있으면 다시 시도 버튼이 보이고 누르면 호출된다', (t) async {
      var n = 0;
      await t.pumpWidget(wrap(ErrorBox('잠시 문제가 생겼어요. 다시 시도해 주세요.', onRetry: () => n++)));
      expect(find.text('다시 시도'), findsOneWidget);
      await t.tap(find.text('다시 시도'));
      await t.pump();
      expect(n, 1);
    });
  });

  group('Poster', () {
    testWidgets('포스터가 없으면(url: null) 제목 앞 두 글자로 대신한다', (t) async {
      await t.pumpWidget(wrap(const Poster(url: null, title: '어쿠스틱 나이트', width: 80, height: 110)));
      expect(find.text('어쿠'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });
    testWidgets('제목이 두 글자 이하면 그대로', (t) async {
      await t.pumpWidget(wrap(const Poster(url: null, title: '전시', width: 80, height: 110)));
      expect(find.text('전시'), findsOneWidget);
    });
  });
}
