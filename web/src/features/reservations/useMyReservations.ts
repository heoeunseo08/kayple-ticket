import { useCallback, useEffect, useState } from 'react';
import type { ApiError } from '../../shared/api/client';
import { reservationsApi } from './api';
import type { Reservation } from './types';

/** 내 예약 목록 (최신순 50건) */
export function useMyReservations() {
  const [items, setItems] = useState<Reservation[] | null>(null);
  const [error, setError] = useState('');
  const reload = useCallback(() => {
    setError('');
    reservationsApi.mine().then((r) => setItems(r.items)).catch((e: ApiError) => setError(e.message));
  }, []);
  useEffect(reload, [reload]);
  return { items, error, reload };
}
