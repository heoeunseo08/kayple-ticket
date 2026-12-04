import { request } from '../../shared/api/client';
import type { Reservation } from './types';

export const reservationsApi = {
  /** Idempotency-Key 를 붙여 재시도해도 예약은 한 번만 만들어진다 */
  reserve: (b: { ticketId: string; showId: string; quantity: number }, idempotencyKey: string) =>
    request<Reservation>('/v1/reservations', { method: 'POST', body: b, auth: true, retry: true, headers: { 'Idempotency-Key': idempotencyKey } }),
  mine: () => request<{ items: Reservation[] }>('/v1/me/reservations', { auth: true }),
  get: (id: string) => request<Reservation>(`/v1/reservations/${encodeURIComponent(id)}`, { auth: true }),
};
