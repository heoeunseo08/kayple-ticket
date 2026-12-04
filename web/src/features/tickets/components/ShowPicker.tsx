import { kst, won } from '../../../shared/lib/format';
import type { TicketDetail } from '../types';

/** 회차 선택 + 매수 */
export function ShowPicker({ t, showId, qty, maxQty, canBuy, onShow, onQty }: {
  t: TicketDetail; showId: string | null; qty: number; maxQty: number; canBuy: boolean;
  onShow: (id: string) => void; onQty: (n: number) => void;
}) {
  return (
    <>
      <h3 className="sec">회차 선택</h3>
      {t.shows.length === 0 ? <p className="empty">예매할 수 있는 회차가 없어요.</p> : (
        <ul className="shows">
          {t.shows.map((s) => (
            <li key={s.id}>
              <button className={`show ${s.id === showId ? 'on' : ''}`} disabled={s.remaining <= 0 || t.status !== 'ON_SALE'} onClick={() => onShow(s.id)}>
                <span>{kst(s.startsAt)}</span>
                <span className="muted sm">{won(s.price)} · {s.remaining > 0 ? `${s.remaining}석 남음` : '매진'}</span>
              </button>
            </li>
          ))}
        </ul>
      )}

      <h3 className="sec">매수</h3>
      <div className="stepper">
        <button className="icon" aria-label="한 장 빼기" disabled={qty <= 1 || !canBuy} onClick={() => onQty(qty - 1)}>−</button>
        <span>{qty}매</span>
        <button className="icon" aria-label="한 장 더하기" disabled={qty >= maxQty || !canBuy} onClick={() => onQty(qty + 1)}>+</button>
        <span className="muted sm">1회 최대 {t.maxPerOrder}매</span>
      </div>
    </>
  );
}
