import { describe, expect, it } from 'vitest';
import { safeFrom } from './redirect';

describe('로그인 뒤 돌아갈 곳', () => {
  it('보던 상세와 고른 회차·매수(쿼리)를 그대로 돌려준다', () => {
    expect(safeFrom({ from: '/tickets/tk_1001?show=s1&qty=2' })).toBe('/tickets/tk_1001?show=s1&qty=2');
  });
  it('바깥 주소, 로그인·가입 화면, 값 없음은 메인으로', () => {
    expect(safeFrom({ from: 'https://evil.example' })).toBe('/');
    expect(safeFrom({ from: '/login' })).toBe('/');
    expect(safeFrom({ from: '/signup' })).toBe('/');
    expect(safeFrom(null)).toBe('/');
  });
});
