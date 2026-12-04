import { useCallback, useEffect, useState } from 'react';
import { api, ApiError, kst, won, type Reservation } from '../api';
import { ErrorBox, Header, Poster, Spinner } from '../ui';

// 내 프로필 → 내 예약. 로그아웃은 프로필 화면에 있다.
export default function My() {
  const [items, setItems] = useState<Reservation[] | null>(null);
  const [err, setErr] = useState('');
  const load = useCallback(() => {
    setErr('');
    api.myReservations().then((r) => setItems(r.items)).catch((e: ApiError) => setErr(e.message));
  }, []);
  useEffect(load, [load]);

  return (
    <>
      <Header back title="내 예약" />
      <main className="page">
        {err ? <ErrorBox message={err} onRetry={load} /> : !items ? <Spinner /> : items.length === 0 ? (
          <p className="empty">아직 예약한 티켓이 없어요.</p>
        ) : (
          <ul className="list">
            {items.map((r) => (
              <li key={r.id} className={`row nolink ${r.status === 'CANCELLED' ? 'dim' : ''}`}>
                <Poster url={r.ticket.posterUrl} title={r.ticket.title} className="thumb" />
                <div className="row-body">
                  <div className="muted sm">{r.status === 'CONFIRMED' ? <span className="badge CONFIRMED">예약 확정</span> : <span className="badge SOLD_OUT">취소됨</span>}</div>
                  <div className="row-title">{r.ticket.title}</div>
                  <div className="muted sm">{kst(r.show.startsAt, true)}</div>
                  <div className="muted sm">{r.ticket.venue} · {r.quantity}매</div>
                  <div className="price">{won(r.totalPrice)}</div>
                </div>
              </li>
            ))}
          </ul>
        )}
      </main>
    </>
  );
}
