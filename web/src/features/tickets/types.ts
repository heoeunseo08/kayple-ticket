export type Status = 'ON_SALE' | 'SOLD_OUT' | 'COMING_SOON';
export interface Ticket {
  id: string; title: string; category: string; categoryName: string; venue: string;
  posterUrl: string | null; minPrice: number; status: Status; remaining: number;
  nextShowAt: string | null; rank?: number;
}
export interface Show { id: string; startsAt: string; price: number; remaining: number }
export interface TicketDetail extends Ticket {
  description: string; notice: string; maxPerOrder: number; saleOpensAt: string | null; shows: Show[];
}
