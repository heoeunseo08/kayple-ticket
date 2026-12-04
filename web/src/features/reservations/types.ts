export interface Reservation {
  id: string; status: 'CONFIRMED' | 'CANCELLED'; quantity: number; unitPrice: number; totalPrice: number;
  createdAt: string; cancelledAt: string | null;
  ticket: { id: string; title: string; category: string; venue: string; posterUrl: string | null };
  show: { id: string; startsAt: string };
}
