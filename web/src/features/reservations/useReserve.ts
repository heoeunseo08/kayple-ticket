import { useRef, useState } from 'react';
import type { ApiError } from '../../shared/api/client';
import { getSession } from '../../shared/api/session';
import { reservationsApi } from './api';
import type { Reservation } from './types';

const newKey = () => (crypto.randomUUID ? crypto.randomUUID() : `${Date.now()}-${Math.random().toString(36).slice(2)}`);

export type ReserveOutcome =
  | { kind: 'needsLogin' }
  | { kind: 'reserved'; reservation: Reservation }
  | { kind: 'failed'; refresh: boolean }; // refresh: 남은 좌석이 바뀌었을 수 있어 상세를 다시 불러야 함

/** 예약하기. 화면 이동은 결과를 받은 페이지가 정한다 (앱의 DetailController.reserve 와 같음) */
export function useReserve() {
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState('');
  // 같은 선택으로 다시 보내면 같은 키 → 중복 예약 방지
  const keyRef = useRef<{ sig: string; key: string } | null>(null);

  const reserve = async (ticketId: string, showId: string, quantity: number): Promise<ReserveOutcome> => {
    if (!getSession()) return { kind: 'needsLogin' };
    const sig = `${showId}:${quantity}`;
    if (keyRef.current?.sig !== sig) keyRef.current = { sig, key: newKey() };
    setSubmitting(true); setError('');
    try {
      const r = await reservationsApi.reserve({ ticketId, showId, quantity }, keyRef.current.key);
      keyRef.current = null;
      return { kind: 'reserved', reservation: r };
    } catch (e) {
      const ae = e as ApiError;
      if (ae.code === 'SESSION_EXPIRED' || ae.code === 'UNAUTHORIZED') return { kind: 'needsLogin' };
      const refresh = ['SOLD_OUT', 'NOT_ENOUGH_SEATS', 'SHOW_NOT_FOUND', 'NOT_ON_SALE_YET'].includes(ae.code);
      if (refresh) keyRef.current = null;
      setError(ae.code === 'NOT_ENOUGH_SEATS' && typeof ae.data.remaining === 'number'
        ? `남은 좌석이 ${ae.data.remaining}석이에요. 매수를 줄여 주세요.` : ae.message);
      return { kind: 'failed', refresh };
    } finally { setSubmitting(false); }
  };

  return { reserve, submitting, error, clearError: () => setError('') };
}
