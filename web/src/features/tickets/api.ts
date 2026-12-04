import { request } from '../../shared/api/client';
import type { Ticket, TicketDetail } from './types';

export const ticketsApi = {
  popular: () => request<{ items: Ticket[] }>('/v1/tickets/popular'),
  list: (cursor?: string | null, category?: string) => {
    const q = new URLSearchParams({ limit: '10' });
    if (cursor) q.set('cursor', cursor);
    if (category) q.set('category', category);
    return request<{ items: Ticket[]; nextCursor: string | null; total: number }>(`/v1/tickets?${q}`);
  },
  detail: (id: string) => request<TicketDetail>(`/v1/tickets/${encodeURIComponent(id)}`),
};
