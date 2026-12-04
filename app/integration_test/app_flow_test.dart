// 실제 API 를 부르는 전체 흐름 테스트 (실기기·에뮬레이터 전용)
//
// 실행: app 폴더에서
//   flutter test integration_test/app_flow_test.dart -d <기기 ID>
// 또는 Android Studio 에서 이 파일을 열고 main() 옆 ▶ 를 누른다.
//
// 흐름: 메인 로드 → 판매 중 티켓 상세 → 회차·매수 선택 → 예약하기 → 로그인 화면
//   → 회원가입(랜덤 아이디, 010+랜덤 8자리, 인증번호 000000) → 상세 복귀·선택 유지 확인
//   → 예약 → 완료 화면 → 내 예약 → 로그아웃
//
// API 는 가끔 느리거나 503 을 주므로 pumpAndSettle 대신 waitFor() 로 조건이 될 때까지 기다린다.
// (로딩 표시 CircularProgressIndicator 는 계속 움직여서 pumpAndSettle 이 끝나지 않을 수도 있다)
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ticket_app/services/session.dart';
import 'package:ticket_app/main.dart';
import 'package:ticket_app/views/detail_view.dart';
import 'package:ticket_app/views/home_view.dart';

/// 판매 중이고 1회 최대 4매, 회차별 좌석이 넉넉한 티켓 (과제 공통 데이터 tk_1001)
const ticketId = 'tk_1001';
const ticketTitle = '밤하늘 라이브: 겨울 콘서트';
const password = 'test1234abc';

/// [finder] 가 화면에 나타날 때까지 실제 시간으로 기다린다.
Future<void> waitFor(WidgetTester t, Finder finder,
    {Duration timeout = const Duration(seconds: 45), String? what}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await t.pump(const Duration(milliseconds: 200));
    if (finder.evaluate().isNotEmpty) {
      // 화면 전환 애니메이션(약 300ms)이 끝나 이전 화면이 가려질 때까지 몇 프레임 더 그린다
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      return;
    }
  }
  throw TestFailure('${timeout.inSeconds}초 안에 나타나지 않음: ${what ?? finder.describeMatch(Plurality.zero)}');
}

/// 화면 안으로 스크롤한 뒤 누른다.
Future<void> tapOn(WidgetTester t, Finder finder) async {
  await t.ensureVisible(finder);
  await t.pump(const Duration(milliseconds: 300));
  await t.tap(finder);
  await t.pump(const Duration(milliseconds: 300));
}

/// 키보드를 내린다 (아래 버튼이 키보드에 가려 눌리지 않는 것을 막는다).
Future<void> hideKeyboard(WidgetTester t) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await t.pump(const Duration(milliseconds: 500));
}

Future<void> type(WidgetTester t, String label, String text) async {
  final f = find.widgetWithText(TextField, label);
  await t.ensureVisible(f);
  await t.enterText(f, text);
  await t.pump(const Duration(milliseconds: 200));
}

/// 상세 화면 아래 바의 "총 결제 금액" 값
String totalPrice(WidgetTester t) {
  final col = find.ancestor(of: find.text('총 결제 금액'), matching: find.byType(Column)).first;
  final texts = t.widgetList<Text>(find.descendant(of: col, matching: find.byType(Text))).map((e) => e.data).toList();
  return texts.last ?? '';
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('비회원 예약 → 회원가입 → 상세 복귀 → 예약 완료 → 내 프로필 → 내 예약 → 로그아웃', (t) async {
    // 이전 실행의 로그인 정보를 지우고 비회원으로 시작
    await Session.instance.load();
    await Session.instance.clear();
    await t.pumpWidget(const TicketApp());

    // 1. 메인: 인기 티켓과 전체 티켓 목록
    await waitFor(t, find.text('지금 인기 있는 티켓'));
    await waitFor(t, find.textContaining('전체 티켓'));
    await waitFor(t, find.text(ticketTitle), what: '티켓 "$ticketTitle"');
    expect(find.text('로그인'), findsOneWidget, reason: '비회원이면 오른쪽 위에 로그인');

    // 2. 판매 중 티켓 상세
    await tapOn(t, find.text(ticketTitle).first);
    await waitFor(t, find.text('회차 선택'));
    await waitFor(t, find.textContaining('석 남음'), what: '예매할 수 있는 회차');
    expect(find.text('판매 중'), findsWidgets);
    expect(find.text('회차를 골라 주세요'), findsOneWidget, reason: '회차를 고르기 전에는 예약 버튼이 안내 문구');

    // 3. 회차·매수 선택 (첫 번째 예매 가능 회차, 2매)
    await tapOn(t, find.textContaining('석 남음').first);
    await waitFor(t, find.text('예약하기'));
    await tapOn(t, find.byIcon(Icons.add));
    expect(find.text('2매'), findsOneWidget);
    final totalBefore = totalPrice(t);
    expect(totalBefore, endsWith('원'), reason: '회차·매수를 고르면 총 결제 금액이 보인다');

    // 4. 예약하기 → 로그인 화면 (보던 화면으로 돌아간다는 안내)
    await tapOn(t, find.widgetWithText(FilledButton, '예약하기'));
    await waitFor(t, find.text('예약하려면 로그인해 주세요. 로그인하면 보던 화면으로 돌아가요.'));

    // 5. 회원가입
    await tapOn(t, find.widgetWithText(TextButton, '회원가입'));
    await waitFor(t, find.text('인증 요청'));
    final rnd = Random();
    final username = 'qa${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}${rnd.nextInt(100)}';
    final phone = '010${rnd.nextInt(100000000).toString().padLeft(8, '0')}';

    await type(t, '이름', '테스트');
    await type(t, '연락처', phone);
    await hideKeyboard(t);
    await tapOn(t, find.widgetWithText(OutlinedButton, '인증 요청'));
    await waitFor(t, find.widgetWithText(TextField, '인증번호'), what: '인증번호 입력칸');
    expect(find.textContaining('재요청'), findsOneWidget, reason: '인증 요청 뒤 재요청 버튼은 30초 동안 잠긴다');

    await type(t, '인증번호', '000000');
    await hideKeyboard(t);
    await tapOn(t, find.widgetWithText(OutlinedButton, '확인'));
    await waitFor(t, find.text('✓ 연락처 인증을 마쳤어요.'));

    await type(t, '아이디', username);
    await waitFor(t, find.text('사용할 수 있는 아이디예요.'));
    await type(t, '비밀번호', password);
    await type(t, '비밀번호 확인', password);
    await hideKeyboard(t);

    final signupBtn = find.widgetWithText(FilledButton, '가입하기');
    await t.ensureVisible(signupBtn);
    expect(t.widget<FilledButton>(signupBtn).onPressed, isNotNull, reason: '모든 입력이 맞으면 가입하기가 켜진다');
    await tapOn(t, signupBtn);

    // 6. 보던 상세 화면으로 복귀, 선택 유지
    await waitFor(t, find.text('로그인했어요. 예약을 이어서 진행해 주세요.'), what: '상세 복귀 스낵바');
    expect(find.text('티켓 상세'), findsOneWidget);
    // 제목은 스크롤 위쪽이라 화면 밖일 수 있어 화면 종류와 티켓 ID 로 확인
    expect(t.widget<DetailScreen>(find.byType(DetailScreen)).ticketId, ticketId, reason: '보던 티켓 상세로 복귀');
    expect(find.text('2매'), findsOneWidget, reason: '매수 유지');
    expect(totalPrice(t), totalBefore, reason: '회차·금액 유지');
    expect(Session.instance.loggedIn, isTrue);
    expect(Session.instance.user?.username, username);

    // 7. 예약 → 완료 화면
    await tapOn(t, find.widgetWithText(FilledButton, '예약하기'));
    await waitFor(t, find.text('예약이 완료됐어요'), timeout: const Duration(seconds: 60));
    expect(find.text(ticketTitle), findsOneWidget);
    expect(find.text('2매'), findsOneWidget);
    expect(find.text(totalBefore), findsOneWidget, reason: '결제 금액이 상세의 총 결제 금액과 같다');
    expect(find.textContaining('rsv_'), findsOneWidget, reason: '예약 번호');

    // 8. 내 프로필 → 내 예약
    await tapOn(t, find.widgetWithText(FilledButton, '내 프로필 보기'));
    await waitFor(t, find.text('@$username'), what: '프로필의 아이디');
    expect(find.text('테스트'), findsOneWidget);
    await waitFor(t, find.textContaining('예약 1건'), what: '프로필의 예약 요약');
    await tapOn(t, find.widgetWithText(ListTile, '내 예약'));
    await waitFor(t, find.text('예약 확정'));
    expect(find.text(ticketTitle), findsOneWidget);

    // 9. 내 예약 → 뒤로 프로필 → 로그아웃 → 메인, 다시 비회원
    await t.pageBack();
    await waitFor(t, find.widgetWithText(OutlinedButton, '로그아웃'), what: '프로필의 로그아웃 버튼');
    await tapOn(t, find.widgetWithText(OutlinedButton, '로그아웃'));
    // 메인은 아까 스크롤한 위치 그대로일 수 있어 제목 대신 오른쪽 위 버튼으로 확인
    await waitFor(t, find.widgetWithText(TextButton, '로그인'), what: '메인의 로그인 버튼');
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('내 프로필'), findsNothing);
    expect(Session.instance.loggedIn, isFalse);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
