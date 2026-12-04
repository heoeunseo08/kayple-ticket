// 네트워크 없이 확인할 수 있는 화면 검증: 로그인 빈 값, 회원가입 입력 안내
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ticket_app/views/login_view.dart';
import 'package:ticket_app/views/signup_view.dart';

Future<void> open(WidgetTester t, Widget screen) async {
  t.view.physicalSize = const Size(800, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(home: screen));
}

Finder field(String label) => find.widgetWithText(TextField, label);

void main() {
  group('로그인 화면', () {
    testWidgets('예약하다 들어오면 안내 문구가 보인다', (t) async {
      await open(t, const LoginScreen(reason: true));
      expect(find.text('예약하려면 로그인해 주세요. 로그인하면 보던 화면으로 돌아가요.'), findsOneWidget);
    });
    testWidgets('메뉴에서 들어오면 안내 문구가 없다', (t) async {
      await open(t, const LoginScreen());
      expect(find.textContaining('예약하려면'), findsNothing);
    });
    testWidgets('빈 값으로 로그인하면 서버에 보내지 않고 안내한다', (t) async {
      await open(t, const LoginScreen());
      await t.tap(find.widgetWithText(FilledButton, '로그인'));
      await t.pump();
      expect(find.text('아이디와 비밀번호를 입력해 주세요.'), findsOneWidget);
    });
    testWidgets('비밀번호만 비어 있어도 안내한다', (t) async {
      await open(t, const LoginScreen());
      await t.enterText(field('아이디'), 'gildong');
      await t.tap(find.widgetWithText(FilledButton, '로그인'));
      await t.pump();
      expect(find.text('아이디와 비밀번호를 입력해 주세요.'), findsOneWidget);
    });
  });

  group('회원가입 화면', () {
    testWidgets('처음에는 가입하기 버튼이 꺼져 있다', (t) async {
      await open(t, const SignupScreen());
      final b = t.widget<FilledButton>(find.widgetWithText(FilledButton, '가입하기'));
      expect(b.onPressed, isNull);
      expect(find.text('인증 요청'), findsOneWidget);
    });

    testWidgets('이름이 1자면 안내한다', (t) async {
      await open(t, const SignupScreen());
      await t.enterText(field('이름'), '홍');
      await t.pump();
      expect(find.text('이름은 2~20자로 입력해 주세요.'), findsOneWidget);
      await t.enterText(field('이름'), '홍길동');
      await t.pump();
      expect(find.text('이름은 2~20자로 입력해 주세요.'), findsNothing);
    });

    testWidgets('연락처에는 숫자만 남는다', (t) async {
      await open(t, const SignupScreen());
      await t.enterText(field('연락처'), '010-12a34');
      await t.pump();
      expect(t.widget<TextField>(field('연락처')).controller!.text, '0101234');
    });

    testWidgets('잘못된 연락처로 인증 요청하면 서버에 보내지 않고 안내한다', (t) async {
      await open(t, const SignupScreen());
      await t.enterText(field('연락처'), '0101234');
      await t.tap(find.text('인증 요청'));
      await t.pump();
      expect(find.text('010으로 시작하는 숫자 11자리를 입력해 주세요.'), findsOneWidget);
      expect(find.text('인증번호'), findsNothing);
    });

    testWidgets('아이디는 소문자로 바뀌고, 규칙에 안 맞으면 안내한다', (t) async {
      await open(t, const SignupScreen());
      await t.enterText(field('아이디'), 'AB');
      await t.pump();
      expect(t.widget<TextField>(field('아이디')).controller!.text, 'ab');
      expect(find.text('영문 소문자로 시작하는 4~20자(영문 소문자, 숫자)로 입력해 주세요.'), findsOneWidget);
      await t.enterText(field('아이디'), '1abc');
      await t.pump();
      expect(find.text('영문 소문자로 시작하는 4~20자(영문 소문자, 숫자)로 입력해 주세요.'), findsOneWidget);
    });

    testWidgets('비밀번호 규칙과 확인 불일치를 안내한다', (t) async {
      await open(t, const SignupScreen());
      await t.enterText(field('비밀번호'), 'abcdefgh');
      await t.pump();
      expect(find.text('영문과 숫자를 모두 넣어 8~64자로 입력해 주세요.'), findsOneWidget);
      await t.enterText(field('비밀번호'), 'test1234abc');
      await t.pump();
      expect(find.text('영문과 숫자를 모두 넣어 8~64자로 입력해 주세요.'), findsNothing);
      await t.enterText(field('비밀번호 확인'), 'test1234abd');
      await t.pump();
      expect(find.text('비밀번호가 같지 않아요.'), findsOneWidget);
      await t.enterText(field('비밀번호 확인'), 'test1234abc');
      await t.pump();
      expect(find.text('비밀번호가 같지 않아요.'), findsNothing);
    });

    testWidgets('연락처 인증 전에는 다 맞게 써도 가입하기가 꺼져 있다', (t) async {
      await open(t, const SignupScreen());
      await t.enterText(field('이름'), '홍길동');
      await t.enterText(field('연락처'), '01012345678');
      await t.enterText(field('비밀번호'), 'test1234abc');
      await t.enterText(field('비밀번호 확인'), 'test1234abc');
      await t.pump();
      final b = t.widget<FilledButton>(find.widgetWithText(FilledButton, '가입하기'));
      expect(b.onPressed, isNull);
    });
  });
}
