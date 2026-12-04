import { Link, useNavigate } from 'react-router-dom';
import { kst, kstDate, maskPhone, won } from '../shared/lib/format';
import { ErrorBox, Header, Spinner } from '../shared/ui';
import { useProfile } from '../features/reservations/useProfile';

export default function ProfilePage() {
  const nav = useNavigate();
  const { me, items, summary, error, reload, logout } = useProfile();
  const next = summary?.upcoming[0];

  return (
    <>
      <Header back title="내 프로필" />
      <main className="page">
        {error && <ErrorBox message={error} onRetry={reload} />}
        {!me ? <Spinner /> : (
          <section className="pass">
            <div className="pass-who">
              <div className="avatar">{me.name.slice(0, 1)}</div>
              <div>
                <div className="pass-name">{me.name}</div>
                <div className="pass-id">@{me.username}</div>
              </div>
            </div>
            <dl className="pass-facts">
              <div><dt>연락처</dt><dd>{maskPhone(me.phone)}</dd></div>
              <div><dt>가입일</dt><dd>{me.createdAt ? kstDate(me.createdAt) : '-'}</dd></div>
            </dl>
          </section>
        )}

        <div className="stats">
          <div className="stat"><b>{summary ? summary.confirmed.length : '–'}</b><span>예약 확정</span></div>
          <div className="stat"><b>{summary ? summary.upcoming.length : '–'}</b><span>다가오는 공연</span></div>
          <div className="stat"><b className="sm-num">{summary ? won(summary.totalPaid) : '–'}</b><span>총 결제</span></div>
        </div>

        <Link to="/my" className="menu-row">
          <div>
            <div className="row-title">내 예약</div>
            <div className="muted sm">{items ? `예약 ${items.length}건${next ? ` · 다가오는 공연 ${kst(next.show.startsAt)}` : ''}` : '불러오는 중…'}</div>
          </div>
          {items && <span className="count">{items.length}</span>}
          <span className="chev" aria-hidden>›</span>
        </Link>

        <button className="btn ghost full" onClick={async () => { await logout(); nav('/', { replace: true }); }}>로그아웃</button>
        <p className="muted sm">계정과 예약은 가입 14일 뒤 자동으로 지워져요.</p>
      </main>
    </>
  );
}
