import { useCallback, useEffect, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { api, ApiError, kst, kstDate, maskPhone, won, type Reservation, type User } from '../api';
import { ErrorBox, Header, Spinner } from '../ui';
import { useSession } from '../useSession';

export default function Profile() {
  const s = useSession();
  const nav = useNavigate();
  // 저장된 사용자 정보로 먼저 그리고, /v1/me 로 최신화
  const [me, setMe] = useState<User | null>(s?.user ?? null);
  const [items, setItems] = useState<Reservation[] | null>(null);
  const [err, setErr] = useState('');

  const load = useCallback(() => {
    setErr('');
    api.me().then(setMe).catch((e: ApiError) => setErr(e.message));
    api.myReservations().then((r) => setItems(r.items)).catch((e: ApiError) => setErr(e.message));
  }, []);
  useEffect(load, [load]);

  const logout = async () => { await api.logout(); nav('/', { replace: true }); };

  const confirmed = items?.filter((r) => r.status === 'CONFIRMED') ?? [];
  const now = Date.now();
  const upcoming = confirmed.filter((r) => new Date(r.show.startsAt).getTime() > now)
    .sort((a, b) => a.show.startsAt.localeCompare(b.show.startsAt));
  const paid = confirmed.reduce((sum, r) => sum + r.totalPrice, 0);

  return (
    <>
      <Header back title="내 프로필" />
      <main className="page">
        {err && <ErrorBox message={err} onRetry={load} />}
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
          <div className="stat"><b>{items ? confirmed.length : '–'}</b><span>예약 확정</span></div>
          <div className="stat"><b>{items ? upcoming.length : '–'}</b><span>다가오는 공연</span></div>
          <div className="stat"><b className="sm-num">{items ? won(paid) : '–'}</b><span>총 결제</span></div>
        </div>

        <Link to="/my" className="menu-row">
          <div>
            <div className="row-title">내 예약</div>
            <div className="muted sm">
              {items ? `예약 ${items.length}건${upcoming[0] ? ` · 다가오는 공연 ${kst(upcoming[0].show.startsAt)}` : ''}` : '불러오는 중…'}
            </div>
          </div>
          {items && <span className="count">{items.length}</span>}
          <span className="chev" aria-hidden>›</span>
        </Link>

        <button className="btn ghost full" onClick={logout}>로그아웃</button>
        <p className="muted sm">계정과 예약은 가입 14일 뒤 자동으로 지워져요.</p>
      </main>
    </>
  );
}
