import { useCallback, useEffect, useState } from 'react';
import type { ApiError } from '../../shared/api/client';
import { ticketsApi } from './api';
import type { Ticket } from './types';

/** 지금 인기 있는 티켓 6개 */
export function usePopularTickets() {
  const [items, setItems] = useState<Ticket[] | null>(null);
  const [error, setError] = useState('');
  const reload = useCallback(() => {
    setError('');
    ticketsApi.popular().then((r) => setItems(r.items)).catch((e: ApiError) => setError(e.message));
  }, []);
  useEffect(reload, [reload]);
  return { items, error, reload };
}
