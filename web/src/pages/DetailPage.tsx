import { useLocation, useNavigate, useParams } from 'react-router-dom';
import { useSession } from '../shared/api/session';
import { kst, won } from '../shared/lib/format';
import { Badge, ErrorBox, Header, Poster, ProfileLink, Spinner } from '../shared/ui';
import { ShowPicker } from '../features/tickets/components/ShowPicker';
import { useTicketDetail } from '../features/tickets/useTicketDetail';
import { useReserve } from '../features/reservations/useReserve';

export default function DetailPage() {
  const { id = '' } = useParams();
  const nav = useNavigate();
  const loc = useLocation();
  const session = useSession();
  const d = useTicketDetail(id);
  const r = useReserve();

  if (d.error) return <><Header back title="티켓 상세" /><main className="page"><ErrorBox message={d.error} onRetry={d.reload} /></main></>;
  if (!d.ticket) return <><Header back title="티켓 상세" /><main className="page"><Spinner /></main></>;
  const t = d.ticket;

  const reserve = async () => {
    if (!d.show) return;
    const out = await r.reserve(t.id, d.show.id, d.qty);
    if (out.kind === 'needsLogin') nav('/login', { state: { from: loc.pathname + loc.search } }); // 돌아오면 URL 의 회차·매수 그대로
    else if (out.kind === 'reserved') nav(`/reservations/${out.reservation.id}/done`, { state: { reservation: out.reservation } });
    else if (out.refresh) d.reload(); // 남은 좌석 최신화
  };

  const label = r.submitting ? '예약 중…' : t.status === 'SOLD_OUT' ? '매진' : t.status === 'COMING_SOON' ? '오픈 예정' : !d.show ? '회차를 골라 주세요' : '예약하기';

  return (
    <>
      <Header back title="티켓 상세" right={session ? <ProfileLink /> : null} />
      <main className="page with-bar">
        <div className="d-hero"><Poster url={t.posterUrl} title={t.title} /></div>
        <div>
          <div className="muted sm"><Badge status={t.status} /> {t.categoryName} · {t.venue}</div>
          <h2 className="d-title">{t.title}</h2>
          <div className="price">{won(t.minPrice)}{t.minPrice ? '~' : ''}</div>
        </div>

        {t.status === 'COMING_SOON' && (
          <div className="notice-box">{t.saleOpensAt ? `${kst(t.saleOpensAt, true)}에 예매가 열려요.` : '곧 예매가 열려요.'}</div>
        )}
        {t.status === 'SOLD_OUT' && <div className="notice-box">모든 회차가 매진됐어요.</div>}

        <ShowPicker
          t={t} showId={d.show?.id ?? null} qty={d.qty} maxQty={d.maxQty} canBuy={d.canBuy}
          onShow={(sid) => { d.selectShow(sid); r.clearError(); }}
          onQty={(n) => { d.setQty(n); r.clearError(); }}
        />

        <h3 className="sec">소개</h3>
        <p className="pre">{t.description}</p>
        <h3 className="sec">유의사항</h3>
        <p className="pre muted">{t.notice}</p>
      </main>

      <div className="bar">
        {r.error && <p className="err">{r.error}</p>}
        <div className="bar-row">
          <div>
            <div className="muted sm">총 결제 금액</div>
            <div className="total">{d.total !== null ? won(d.total) : '-'}</div>
          </div>
          <button className="btn" disabled={!d.canBuy || r.submitting} onClick={reserve}>{label}</button>
        </div>
      </div>
    </>
  );
}
