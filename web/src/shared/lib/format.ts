// 표시 형식 (금액, 한국 시각, 연락처 가리기)
import type { Status } from '../../features/tickets/types';

export const won = (n: number) => (n === 0 ? '무료' : `${n.toLocaleString('ko-KR')}원`);
export function kst(iso: string, withYear = false) {
  return new Intl.DateTimeFormat('ko-KR', {
    timeZone: 'Asia/Seoul', ...(withYear ? { year: 'numeric' } : {}), month: 'long', day: 'numeric', weekday: 'short', hour: '2-digit', minute: '2-digit', hour12: false,
  }).format(new Date(iso));
}
export const statusLabel: Record<Status, string> = { ON_SALE: '판매 중', SOLD_OUT: '매진', COMING_SOON: '오픈 예정' };

/** 01012345678 → 010-****-5678 */
export const maskPhone = (p: string) => (p.length === 11 ? `${p.slice(0, 3)}-****-${p.slice(7)}` : p);
/** UTC → 한국 날짜 2026.12.01 (앱과 같은 형식) */
export function kstDate(iso: string) {
  const d = new Date(new Date(iso).getTime() + 9 * 3600_000);
  const p = (n: number) => String(n).padStart(2, '0');
  return `${d.getUTCFullYear()}.${p(d.getUTCMonth() + 1)}.${p(d.getUTCDate())}`;
}
