import { useCallback, useEffect, useState } from 'react';
import type { ApiError } from '../../shared/api/client';
import { getSession } from '../../shared/api/session';
import { authApi } from '../auth/api';
import type { User } from '../auth/types';
import { reservationsApi } from './api';
import { summarize } from './summary';
import type { Reservation } from './types';

/** 내 프로필: 회원 정보(/v1/me) + 예약 요약 */
export function useProfile() {
  const [me, setMe] = useState<User | null>(getSession()?.user ?? null); // 저장된 정보로 먼저 그리고 최신화
  const [items, setItems] = useState<Reservation[] | null>(null);
  const [error, setError] = useState('');
  const reload = useCallback(() => {
    setError('');
    authApi.me().then(setMe).catch((e: ApiError) => setError(e.message));
    reservationsApi.mine().then((r) => setItems(r.items)).catch((e: ApiError) => setError(e.message));
  }, []);
  useEffect(reload, [reload]);
  return { me, items, summary: items ? summarize(items) : null, error, reload, logout: authApi.logout };
}
