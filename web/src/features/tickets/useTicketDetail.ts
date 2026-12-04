import { useCallback, useEffect, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import type { ApiError } from '../../shared/api/client';
import { ticketsApi } from './api';
import type { TicketDetail } from './types';

/**
 * 티켓 상세 + 회차·매수 선택.
 * 선택은 URL(?show=&qty=)에 둔다 → 로그인·회원가입 뒤 돌아와도 그대로 남는다.
 */
export function useTicketDetail(id: string) {
  const [ticket, setTicket] = useState<TicketDetail | null>(null);
  const [error, setError] = useState('');
  const [sp, setSp] = useSearchParams();

  const reload = useCallback(() => {
    setError('');
    ticketsApi.detail(id).then(setTicket).catch((e: ApiError) => setError(e.code === 'TICKET_NOT_FOUND' ? '없는 티켓이에요.' : e.message));
  }, [id]);
  useEffect(reload, [reload]);

  const set = (patch: Record<string, string>) => {
    const next = new URLSearchParams(sp);
    Object.entries(patch).forEach(([k, v]) => next.set(k, v));
    setSp(next, { replace: true });
  };

  const showId = sp.get('show');
  const show = ticket?.shows.find((s) => s.id === showId) ?? null;
  const maxQty = ticket ? (show ? Math.min(ticket.maxPerOrder, show.remaining) : ticket.maxPerOrder) : 1;
  const qty = Math.min(Math.max(1, Number(sp.get('qty')) || 1), Math.max(1, maxQty));
  const canBuy = ticket?.status === 'ON_SALE' && !!show && show.remaining > 0;

  return {
    ticket, error, reload,
    show, qty, maxQty, canBuy,
    total: show ? show.price * qty : null,
    selectShow: (sid: string) => set({ show: sid }),
    setQty: (n: number) => set({ qty: String(n) }),
  };
}
