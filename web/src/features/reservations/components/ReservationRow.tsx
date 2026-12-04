import { kst, won } from '../../../shared/lib/format';
import { Poster } from '../../../shared/ui';
import type { Reservation } from '../types';

export function ReservationRow({ r }: { r: Reservation }) {
  return (
    <li className={`row nolink ${r.status === 'CANCELLED' ? 'dim' : ''}`}>
      <Poster url={r.ticket.posterUrl} title={r.ticket.title} className="thumb" />
      <div className="row-body">
        <div className="muted sm">{r.status === 'CONFIRMED' ? <span className="badge CONFIRMED">예약 확정</span> : <span className="badge SOLD_OUT">취소됨</span>}</div>
        <div className="row-title">{r.ticket.title}</div>
        <div className="muted sm">{kst(r.show.startsAt, true)}</div>
        <div className="muted sm">{r.ticket.venue} · {r.quantity}매</div>
        <div className="price">{won(r.totalPrice)}</div>
      </div>
    </li>
  );
}
