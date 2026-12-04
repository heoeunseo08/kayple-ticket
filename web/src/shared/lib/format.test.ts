import { describe, expect, it } from 'vitest';
import { kst, kstDate, maskPhone, won } from './format';

describe('표시 형식', () => {
  it('금액: 0원은 무료', () => {
    expect(won(0)).toBe('무료');
    expect(won(220000)).toBe('220,000원');
  });
  it('UTC → 한국 시각', () => {
    expect(kst('2026-12-05T09:00:00Z')).toContain('18:00');
    expect(kstDate('2026-12-31T15:00:00Z')).toBe('2027.01.01');
  });
  it('연락처 가운데 4자리를 가린다', () => {
    expect(maskPhone('01012345678')).toBe('010-****-5678');
  });
});
