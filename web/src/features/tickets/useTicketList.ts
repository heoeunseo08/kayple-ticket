import { useCallback, useEffect, useRef, useState } from 'react';
import type { ApiError } from '../../shared/api/client';
import { ticketsApi } from './api';
import type { Ticket } from './types';

export const CATEGORIES: [string, string][] = [['', '전체'], ['CONCERT', '콘서트'], ['MUSICAL', '뮤지컬'], ['EXHIBITION', '전시'], ['SPORTS', '스포츠']];

/** 전체 티켓: 카테고리, 커서로 다음 쪽 */
export function useTicketList() {
  const [category, setCategory] = useState('');
  const [items, setItems] = useState<Ticket[]>([]);
  const [cursor, setCursor] = useState<string | null>(null);
  const [total, setTotal] = useState<number | null>(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');
  const gen = useRef(0); // 카테고리를 빨리 바꿀 때 늦게 온 이전 응답은 버린다 (앱의 HomeController._gen 과 같음)

  const load = useCallback(async (reset: boolean, from: string | null) => {
    const my = reset ? ++gen.current : gen.current;
    setLoading(true); setError('');
    try {
      const r = await ticketsApi.list(reset ? null : from, category || undefined);
      if (my !== gen.current) return;
      setItems((prev) => {
        const base = reset ? [] : prev;
        const seen = new Set(base.map((t) => t.id));
        return [...base, ...r.items.filter((t) => !seen.has(t.id))];
      });
      setCursor(r.nextCursor); setTotal(r.total);
    } catch (e) {
      if (my === gen.current) setError((e as ApiError).message);
    } finally {
      if (my === gen.current) setLoading(false);
    }
  }, [category]);

  useEffect(() => { setItems([]); setCursor(null); setTotal(null); load(true, null); }, [load]);

  return {
    category, setCategory, items, total, loading, error,
    hasMore: !!cursor,
    isEmpty: !loading && !error && items.length === 0 && total === 0,
    loadMore: () => load(false, cursor),
    retry: () => load(items.length === 0, cursor),
  };
}
