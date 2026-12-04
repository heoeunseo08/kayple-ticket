import { Link } from 'react-router-dom';
import { won } from '../../../shared/lib/format';
import { Badge, Poster } from '../../../shared/ui';
import type { Ticket } from '../types';

/** 인기 티켓 카드. 순위는 포스터 밖, 제목 왼쪽 — 포스터 속 글자를 가리지 않게 */
export function PopularCard({ t }: { t: Ticket }) {
  return (
    <Link to={`/tickets/${t.id}`} className="pop">
      <div className="pop-img"><Poster url={t.posterUrl} title={t.title} /></div>
      <div className="pop-cap">
        <span className="rank">{String(t.rank ?? '').padStart(2, '0')}</span>
        <div>
          <div className="pop-title">{t.title}</div>
          <div className="muted sm"><Badge status={t.status} /> {won(t.minPrice)}{t.minPrice ? '~' : ''}</div>
        </div>
      </div>
    </Link>
  );
}
