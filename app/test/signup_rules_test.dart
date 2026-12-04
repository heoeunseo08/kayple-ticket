// 회원가입 입력 규칙 (API 문서 "회원가입" 입력 규칙 표)
import 'package:flutter_test/flutter_test.dart';
import 'package:ticket_app/utils/validators.dart';

void main() {
  group('연락처: 숫자만 11자리, 010으로 시작', () {
    test('맞는 번호', () {
      expect(isValidPhone('01012345678'), isTrue);
      expect(isValidPhone('01000000000'), isTrue);
    });
    test('틀린 번호', () {
      expect(isValidPhone(''), isFalse);
      expect(isValidPhone('0101234567'), isFalse, reason: '10자리');
      expect(isValidPhone('010123456789'), isFalse, reason: '12자리');
      expect(isValidPhone('01112345678'), isFalse, reason: '011로 시작');
      expect(isValidPhone('010-1234-5678'), isFalse, reason: '하이픈');
      expect(isValidPhone('010 12345678'), isFalse, reason: '공백');
    });
  });

  group('아이디: 영문 소문자로 시작하는 4~20자(영문 소문자, 숫자)', () {
    test('맞는 아이디', () {
      expect(isValidUsername('gildong'), isTrue);
      expect(isValidUsername('abcd'), isTrue, reason: '4자');
      expect(isValidUsername('a' * 20), isTrue, reason: '20자');
      expect(isValidUsername('qa2026x'), isTrue);
    });
    test('틀린 아이디', () {
      expect(isValidUsername('abc'), isFalse, reason: '3자');
      expect(isValidUsername('a' * 21), isFalse, reason: '21자');
      expect(isValidUsername('1abcd'), isFalse, reason: '숫자로 시작');
      expect(isValidUsername('Gildong'), isFalse, reason: '대문자');
      expect(isValidUsername('gil_dong'), isFalse, reason: '밑줄');
      expect(isValidUsername('길동이다'), isFalse, reason: '한글');
    });
  });

  group('비밀번호: 영문과 숫자를 모두 넣어 8~64자', () {
    test('맞는 비밀번호', () {
      expect(isValidPassword('test1234'), isTrue, reason: '8자');
      expect(isValidPassword('ticket2026!'), isTrue, reason: 'API 문서 예시, 기호 허용');
      expect(isValidPassword('A1${'b' * 62}'), isTrue, reason: '64자');
    });
    test('틀린 비밀번호', () {
      expect(isValidPassword('test123'), isFalse, reason: '7자');
      expect(isValidPassword('A1${'b' * 63}'), isFalse, reason: '65자');
      expect(isValidPassword('abcdefgh'), isFalse, reason: '숫자 없음');
      expect(isValidPassword('12345678'), isFalse, reason: '영문 없음');
      expect(isValidPassword('비밀번호1234'), isFalse, reason: '한글은 영문이 아님');
    });
  });
}
