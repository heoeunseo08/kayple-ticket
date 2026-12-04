import { describe, expect, it } from 'vitest';
import { summarize } from './summary';
import type { Reservation } from './types';

const r = (status: Reservation['status'], startsAt: string, totalPrice: number) =>
  ({ id: startsAt, status, quantity: 1, unitPrice: totalPrice, totalPrice, createdAt: '', cancelledAt: null,
    ticket: { id: 't', title: 't', category: 'C', venue: 'v', posterUrl: null }, show: { id: 's', startsAt } }) as Reservation;

describe('프로필 예약 요약', () => {
  it('확정 예약만 세고, 다가오는 공연은 가까운 순', () => {
    const s = summarize([
      r('CONFIRMED', '2026-12-10T09:00:00Z', 10000),
      r('CONFIRMED', '2026-12-01T09:00:00Z', 20000),
      r('CANCELLED', '2026-12-11T09:00:00Z', 30000),
      r('CONFIRMED', '2026-12-08T09:00:00Z', 40000),
    ], Date.UTC(2026, 11, 4));
    expect(s.confirmed).toHaveLength(3);
    expect(s.totalPaid).toBe(70000);
    expect(s.upcoming.map((x) => x.show.startsAt)).toEqual(['2026-12-08T09:00:00Z', '2026-12-10T09:00:00Z']);
  });
});
