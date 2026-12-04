import { Link } from 'react-router-dom';
import { useSession } from '../shared/api/session';
import { ErrorBox, Header, ProfileLink, Spinner } from '../shared/ui';
import { PopularCard } from '../features/tickets/components/PopularCard';
import { TicketCard } from '../features/tickets/components/TicketCard';
import { usePopularTickets } from '../features/tickets/usePopularTickets';
import { CATEGORIES, useTicketList } from '../features/tickets/useTicketList';

export default function HomePage() {
  const session = useSession();
  const popular = usePopularTickets();
  const list = useTicketList();

  return (
    <>
      <Header right={session ? <ProfileLink /> : <Link to="/login" className="link">로그인</Link>} />
      <main className="page">
        <section>
          <h2 className="sec">지금 인기 있는 티켓</h2>
          {popular.error ? <ErrorBox message={popular.error} onRetry={popular.reload} /> : !popular.items ? <Spinner /> : (
            <div className="hscroll">{popular.items.map((t) => <PopularCard key={t.id} t={t} />)}</div>
          )}
        </section>

        <section>
          <h2 className="sec">전체 티켓 {list.total !== null && <span className="muted">{list.total}</span>}</h2>
          <div className="chips">
            {CATEGORIES.map(([v, l]) => <button key={v} className={`chip ${list.category === v ? 'on' : ''}`} onClick={() => list.setCategory(v)}>{l}</button>)}
          </div>
          <ul className="grid">{list.items.map((t) => <li key={t.id}><TicketCard t={t} /></li>)}</ul>
          {list.loading && <Spinner />}
          {list.error && <ErrorBox message={list.error} onRetry={list.retry} />}
          {!list.loading && !list.error && list.hasMore && <button className="btn ghost full" onClick={list.loadMore}>더 보기</button>}
          {list.isEmpty && <p className="empty">티켓이 없어요.</p>}
        </section>
      </main>
    </>
  );
}
