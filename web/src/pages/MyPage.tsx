import { ErrorBox, Header, Spinner } from '../shared/ui';
import { ReservationRow } from '../features/reservations/components/ReservationRow';
import { useMyReservations } from '../features/reservations/useMyReservations';

// 내 프로필 → 내 예약. 로그아웃은 프로필 화면에 있다.
export default function MyPage() {
  const { items, error, reload } = useMyReservations();
  return (
    <>
      <Header back title="내 예약" />
      <main className="page">
        {error ? <ErrorBox message={error} onRetry={reload} /> : !items ? <Spinner /> : items.length === 0 ? (
          <p className="empty">아직 예약한 티켓이 없어요.</p>
        ) : (
          <ul className="list">{items.map((r) => <ReservationRow key={r.id} r={r} />)}</ul>
        )}
      </main>
    </>
  );
}
