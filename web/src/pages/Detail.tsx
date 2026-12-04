import { useCallback, useEffect, useRef, useState } from 'react';
import { useLocation, useNavigate, useParams, useSearchParams } from 'react-router-dom';
import { api, ApiError, kst, won, type TicketDetail } from '../api';
import { Badge, ErrorBox, Header, Poster, Spinner } from '../ui';
import { getSession } from '../api';
import { Link } from 'react-router-dom';
import { useSession } from '../useSession';

const newKey = () => (crypto.randomUUID ? crypto.randomUUID() : `${Date.now()}-${Math.random().toString(36).slice(2)}`);

export default function Detail() {
  const { id = '' } = useParams();
  const nav = useNavigate();
  const loc = useLocation();
  // 선택한 회차/매수는 URL 에 둔다 → 로그인·회원가입 뒤 돌아와도 그대로 남아 있음
  const [sp, setSp] = useSearchParams();
  const session = useSession();
  const showId = sp.get('show');
  const qty = Math.max(1, Number(sp.get('qty')) || 1);

  const [t, setT] = useState<TicketDetail | null>(null);
  const [err, setErr] = useState('');
  const [submitting, setSubmitting] = useState(false);
  const [rErr, setRErr] = useState('');
  // 같은 선택으로 재시도할 때는 같은 키 → 중복 예약 방지
  const keyRef = useRef<{ sig: string; key: string } | null>(null);

  const load = useCallback(() => {
    setErr('');
    api.ticket(id).then(setT).catch((e: ApiError) => setErr(e.code === 'TICKET_NOT_FOUND' ? '없는 티켓이에요.' : e.message));
  }, [id]);
  useEffect(load, [load]);

  const update = (patch: Record<string, string>) => {
    const next = new URLSearchParams(sp);
    Object.entries(patch).forEach(([k, v]) => next.set(k, v));
    setSp(next, { replace: true });
    setRErr('');
  };

  if (err) return <><Header back title="티켓 상세" /><main className="page"><ErrorBox message={err} onRetry={load} /></main></>;
  if (!t) return <><Header back title="티켓 상세" /><main className="page"><Spinner /></main></>;

  const show = t.shows.find((s) => s.id === showId) ?? null;
  const max = show ? Math.min(t.maxPerOrder, show.remaining) : t.maxPerOrder;
  const q = Math.min(qty, Math.max(1, max));
  const total = show ? show.price * q : 0;
  const canBuy = t.status === 'ON_SALE' && !!show && show.remaining > 0;

  const reserve = async () => {
    if (!show) return;
    if (!getSession()) {
      nav('/login', { state: { from: loc.pathname + loc.search } });
      return;
    }
    const sig = `${show.id}:${q}`;
    if (keyRef.current?.sig !== sig) keyRef.current = { sig, key: newKey() };
    setSubmitting(true); setRErr('');
    try {
      const r = await api.reserve({ ticketId: t.id, showId: show.id, quantity: q }, keyRef.current.key);
      keyRef.current = null;
      nav(`/reservations/${r.id}/done`, { replace: false, state: { reservation: r } });
    } catch (e) {
      const ae = e as ApiError;
      if (ae.code === 'SESSION_EXPIRED' || ae.code === 'UNAUTHORIZED') {
        nav('/login', { state: { from: loc.pathname + loc.search } });
        return;
      }
      if (['SOLD_OUT', 'NOT_ENOUGH_SEATS', 'SHOW_NOT_FOUND', 'NOT_ON_SALE_YET'].includes(ae.code)) {
        keyRef.current = null;
        load(); // 남은 좌석 최신화
      }
      setRErr(ae.code === 'NOT_ENOUGH_SEATS' && typeof ae.data.remaining === 'number'
        ? `남은 좌석이 ${ae.data.remaining}석이에요. 매수를 줄여 주세요.` : ae.message);
    } finally { setSubmitting(false); }
  };

  return (
    <>
      <Header back title="티켓 상세" right={session ? <Link to="/profile" className="link">내 프로필</Link> : null} />
      <main className="page with-bar">
        <div className="detail-top">
          <Poster url={t.posterUrl} title={t.title} className="big" />
          <div>
            <div className="muted sm">{t.categoryName} · <Badge status={t.status} /></div>
            <h2 className="d-title">{t.title}</h2>
            <div className="muted">{t.venue}</div>
            <div className="price">{won(t.minPrice)}{t.minPrice ? '~' : ''}</div>
          </div>
        </div>

        {t.status === 'COMING_SOON' && (
          <div className="notice-box">{t.saleOpensAt ? `${kst(t.saleOpensAt, true)}에 예매가 열려요.` : '곧 예매가 열려요.'}</div>
        )}
        {t.status === 'SOLD_OUT' && <div className="notice-box">모든 회차가 매진됐어요.</div>}

        <h3 className="sec">회차 선택</h3>
        {t.shows.length === 0 ? <p className="empty">예매할 수 있는 회차가 없어요.</p> : (
          <ul className="shows">
            {t.shows.map((s) => {
              const disabled = s.remaining <= 0 || t.status !== 'ON_SALE';
              return (
                <li key={s.id}>
                  <button className={`show ${s.id === showId ? 'on' : ''}`} disabled={disabled} onClick={() => update({ show: s.id })}>
                    <span>{kst(s.startsAt)}</span>
                    <span className="muted sm">{won(s.price)} · {s.remaining > 0 ? `${s.remaining}석 남음` : '매진'}</span>
                  </button>
                </li>
              );
            })}
          </ul>
        )}

        <h3 className="sec">매수</h3>
        <div className="stepper">
          <button className="icon" aria-label="한 장 빼기" disabled={q <= 1 || !canBuy} onClick={() => update({ qty: String(q - 1) })}>−</button>
          <span>{q}매</span>
          <button className="icon" aria-label="한 장 더하기" disabled={q >= max || !canBuy} onClick={() => update({ qty: String(q + 1) })}>+</button>
          <span className="muted sm">1회 최대 {t.maxPerOrder}매</span>
        </div>

        <h3 className="sec">소개</h3>
        <p className="pre">{t.description}</p>
        <h3 className="sec">유의사항</h3>
        <p className="pre muted">{t.notice}</p>
      </main>

      <div className="bar">
        {rErr && <p className="err">{rErr}</p>}
        <div className="bar-row">
          <div>
            <div className="muted sm">총 결제 금액</div>
            <div className="total">{show ? won(total) : '-'}</div>
          </div>
          <button className="btn" disabled={!canBuy || submitting} onClick={reserve}>
            {submitting ? '예약 중…' : t.status === 'SOLD_OUT' ? '매진' : t.status === 'COMING_SOON' ? '오픈 예정' : !show ? '회차를 골라 주세요' : '예약하기'}
          </button>
        </div>
      </div>
    </>
  );
}
