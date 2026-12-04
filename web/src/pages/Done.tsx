import { useEffect, useState } from 'react';
import { Link, useLocation, useParams } from 'react-router-dom';
import { api, ApiError, kst, won, type Reservation } from '../api';
import { ErrorBox, Header, Poster, Spinner } from '../ui';

export default function Done() {
  const { id = '' } = useParams();
  const passed = (useLocation().state as { reservation?: Reservation } | null)?.reservation;
  const [r, setR] = useState<Reservation | null>(passed ?? null);
  const [err, setErr] = useState('');
  const load = () => { setErr(''); api.reservation(id).then(setR).catch((e: ApiError) => setErr(e.message)); };
  useEffect(() => { if (!passed) load(); }, [id]); // eslint-disable-line react-hooks/exhaustive-deps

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
