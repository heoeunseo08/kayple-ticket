import { useCallback, useEffect, useState } from 'react';
import { Link, useLocation, useParams } from 'react-router-dom';
import type { ApiError } from '../shared/api/client';
import { kst, won } from '../shared/lib/format';
import { ErrorBox, Header, Poster, Spinner } from '../shared/ui';
import { reservationsApi } from '../features/reservations/api';
import type { Reservation } from '../features/reservations/types';

export default function DonePage() {
  const { id = '' } = useParams();
  // 상세에서 넘겨준 예약이 있으면 그대로 쓰고, 새로고침 등으로 없으면 다시 불러온다
  const passed = (useLocation().state as { reservation?: Reservation } | null)?.reservation;
  const [r, setR] = useState<Reservation | null>(passed ?? null);
  const [err, setErr] = useState('');
  const load = useCallback(() => { setErr(''); reservationsApi.get(id).then(setR).catch((e: ApiError) => setErr(e.message)); }, [id]);
  useEffect(() => { if (!passed) load(); }, [passed, load]);

  return (
    <>
      <Header title="예약 완료" />
      <main className="page">
        {err ? <ErrorBox message={err} onRetry={load} /> : !r ? <Spinner /> : (
          <>
            <div className="done-hero"><div className="check">✓</div><h2>예약이 완료됐어요</h2></div>
            <div className="card">
              <div className="row nolink"><Poster url={r.ticket.posterUrl} title={r.ticket.title} className="thumb" />
                <div className="row-body">
                  <div className="row-title">{r.ticket.title}</div>
                  <div className="muted sm">{r.ticket.venue}</div>
                </div>
              </div>
              <dl className="kv">
                <dt>예약 번호</dt><dd>{r.id}</dd>
                <dt>관람 일시</dt><dd>{kst(r.show.startsAt, true)}</dd>
                <dt>매수</dt><dd>{r.quantity}매</dd>
                <dt>결제 금액</dt><dd className="price">{won(r.totalPrice)}</dd>
              </dl>
            </div>
            <Link to="/profile" replace className="btn full">내 프로필 보기</Link>
            <Link to="/" replace className="btn ghost full">홈으로</Link>
          </>
        )}
      </main>
    </>
  );
}
