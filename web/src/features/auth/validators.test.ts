import { describe, expect, it } from 'vitest';
import { isValidCode, isValidName, isValidPassword, isValidPhone, isValidUsername } from './validators';

describe('회원가입 입력 규칙 (API 문서)', () => {
  it('연락처: 010으로 시작하는 숫자 11자리', () => {
    expect(isValidPhone('01012345678')).toBe(true);
    expect(isValidPhone('0101234567')).toBe(false);
    expect(isValidPhone('01112345678')).toBe(false);
    expect(isValidPhone('010-1234-5678')).toBe(false);
  });
  it('아이디: 영문 소문자로 시작하는 4~20자', () => {
    expect(isValidUsername('gildong')).toBe(true);
    expect(isValidUsername('abc')).toBe(false);
    expect(isValidUsername('1abcd')).toBe(false);
    expect(isValidUsername('Gildong')).toBe(false);
    expect(isValidUsername('a'.repeat(20))).toBe(true);
    expect(isValidUsername('a'.repeat(21))).toBe(false);
  });
  it('비밀번호: 영문과 숫자를 모두 넣어 8~64자', () => {
    expect(isValidPassword('ticket2026')).toBe(true);
    expect(isValidPassword('ticketabc')).toBe(false);
    expect(isValidPassword('12345678')).toBe(false);
    expect(isValidPassword('a1')).toBe(false);
  });
  it('이름 2~20자, 인증번호 6자리', () => {
    expect(isValidName(' 홍 ')).toBe(false);
    expect(isValidName('홍길동')).toBe(true);
    expect(isValidCode('000000')).toBe(true);
    expect(isValidCode('00000')).toBe(false);
  });
});
