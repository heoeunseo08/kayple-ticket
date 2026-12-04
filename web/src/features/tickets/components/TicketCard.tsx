import { Link } from 'react-router-dom';
import { kst, won } from '../../../shared/lib/format';
import { Badge, Poster } from '../../../shared/ui';
import type { Ticket } from '../types';

/** 전체 티켓 2열 격자의 카드 */
export function TicketCard({ t }: { t: Ticket }) {
  return (
    <Link to={`/tickets/${t.id}`} className={`gcard ${t.status !== 'ON_SALE' ? 'dim' : ''}`}>
      <Poster url={t.posterUrl} title={t.title} />
      <div><Badge status={t.status} /></div>
      <div className="row-title">{t.title}</div>
      <div className="muted sm">{t.venue}</div>
      {t.nextShowAt && <div className="muted sm">{kst(t.nextShowAt)}</div>}
      <div className="price">{won(t.minPrice)}{t.minPrice ? '~' : ''}</div>
    </Link>
  );
}
