import type { Reservation } from './types';

/** 프로필의 예약 요약: 확정 건수, 다가오는 공연(가까운 순), 총 결제 금액. 확정 예약만 센다 */
export function summarize(items: Reservation[], now = Date.now()) {
  const confirmed = items.filter((r) => r.status === 'CONFIRMED');
  const upcoming = confirmed
    .filter((r) => new Date(r.show.startsAt).getTime() > now)
    .sort((a, b) => a.show.startsAt.localeCompare(b.show.startsAt));
  const totalPaid = confirmed.reduce((sum, r) => sum + r.totalPrice, 0);
  return { confirmed, upcoming, totalPaid };
}
