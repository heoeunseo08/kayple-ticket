import { useCallback, useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { api, ApiError, kst, won, type Ticket } from '../api';
import { Badge, ErrorBox, Header, Poster, ProfileLink, Spinner } from '../ui';
import { useSession } from '../useSession';

const CATS = [['', '전체'], ['CONCERT', '콘서트'], ['MUSICAL', '뮤지컬'], ['EXHIBITION', '전시'], ['SPORTS', '스포츠']];

export default function Home() {
  const s = useSession();
  const [popular, setPopular] = useState<Ticket[] | null>(null);
  const [popErr, setPopErr] = useState('');
  const [cat, setCat] = useState('');
  const [items, setItems] = useState<Ticket[]>([]);
  const [cursor, setCursor] = useState<string | null>(null);
  const [total, setTotal] = useState<number | null>(null);
  const [loading, setLoading] = useState(false);
  const [listErr, setListErr] = useState('');

  const loadPopular = useCallback(() => {
    setPopErr('');
    api.popular().then((r) => setPopular(r.items)).catch((e: ApiError) => setPopErr(e.message));
  }, []);
  useEffect(loadPopular, [loadPopular]);

  const loadList = useCallback(async (reset: boolean, c: string | null) => {
    setLoading(true); setListErr('');
    try {
      const r = await api.tickets(reset ? null : c, cat || undefined);
      setItems((prev) => {
        const base = reset ? [] : prev;
        const seen = new Set(base.map((t) => t.id));
        return [...base, ...r.items.filter((t) => !seen.has(t.id))];
      });
      setCursor(r.nextCursor); setTotal(r.total);
    } catch (e) { setListErr((e as ApiError).message); } finally { setLoading(false); }
  }, [cat]);
  useEffect(() => { setItems([]); setCursor(null); setTotal(null); loadList(true, null); }, [loadList]);

  return (
    <>
      <Header right={s ? <ProfileLink /> : <Link to="/login" className="link">로그인</Link>} />
      <main className="page">
        <section>
          <h2 className="sec">지금 인기 있는 티켓</h2>
          {popErr ? <ErrorBox message={popErr} onRetry={loadPopular} /> : !popular ? <Spinner /> : (
            <div className="hscroll">
              {popular.map((t) => (
                <Link key={t.id} to={`/tickets/${t.id}`} className="pop">
                  <div className="pop-img"><Poster url={t.posterUrl} title={t.title} /></div>
                  {/* 순위는 포스터 밖, 제목 왼쪽 — 포스터 속 글자를 가리지 않게 */}
                  <div className="pop-cap">
                    <span className="rank">{String(t.rank ?? '').padStart(2, '0')}</span>
                    <div>
                      <div className="pop-title">{t.title}</div>
                      <div className="muted sm"><Badge status={t.status} /> {won(t.minPrice)}{t.minPrice ? '~' : ''}</div>
                    </div>
                  </div>
                </Link>
              ))}
            </div>
          )}
        </section>

        <section>
          <h2 className="sec">전체 티켓 {total !== null && <span className="muted">{total}</span>}</h2>
          <div className="chips">
            {CATS.map(([v, l]) => <button key={v} className={`chip ${cat === v ? 'on' : ''}`} onClick={() => setCat(v)}>{l}</button>)}
          </div>
          <ul className="grid">
            {items.map((t) => (
              <li key={t.id}>
                <Link to={`/tickets/${t.id}`} className={`gcard ${t.status !== 'ON_SALE' ? 'dim' : ''}`}>
                  <Poster url={t.posterUrl} title={t.title} />
                  <div><Badge status={t.status} /></div>
                  <div className="row-title">{t.title}</div>
                  <div className="muted sm">{t.venue}</div>
                  {t.nextShowAt && <div className="muted sm">{kst(t.nextShowAt)}</div>}
                  <div className="price">{won(t.minPrice)}{t.minPrice ? '~' : ''}</div>
                </Link>
              </li>
            ))}
          </ul>
          {loading && <Spinner />}
          {listErr && <ErrorBox message={listErr} onRetry={() => loadList(items.length === 0, cursor)} />}
          {!loading && !listErr && cursor && <button className="btn ghost full" onClick={() => loadList(false, cursor)}>더 보기</button>}
          {!loading && !listErr && items.length === 0 && total === 0 && <p className="empty">티켓이 없어요.</p>}
        </section>
      </main>
    </>
  );
}
