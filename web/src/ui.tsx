import { useNavigate } from 'react-router-dom';
import type { ReactNode } from 'react';
import type { Status } from './api';
import { statusLabel } from './api';

export function Header({ title, back, right }: { title?: string; back?: boolean; right?: ReactNode }) {
  const nav = useNavigate();
  return (
    <header className="hdr">
      {back ? <button className="icon" aria-label="뒤로" onClick={() => (history.length > 1 ? nav(-1) : nav('/'))}>‹</button> : <span className="logo">TICKET</span>}
      <h1>{title}</h1>
      <div className="hdr-right">{right}</div>
    </header>
  );
}
export const Spinner = () => <div className="spinner" role="status" aria-label="불러오는 중" />;
export function ErrorBox({ message, onRetry }: { message: string; onRetry?: () => void }) {
  return (
    <div className="errbox">
      <p>{message}</p>
      {onRetry && <button className="btn ghost sm" onClick={onRetry}>다시 시도</button>}
    </div>
  );
}
export const Badge = ({ status }: { status: Status }) => <span className={`badge ${status}`}>{statusLabel[status]}</span>;
export function Poster({ url, title, className = '' }: { url: string | null; title: string; className?: string }) {
  return url
    ? <img className={`poster ${className}`} src={url} alt={title} loading="lazy" onError={(e) => { (e.target as HTMLImageElement).style.visibility = 'hidden'; }} />
    : <div className={`poster noimg ${className}`}>{title.slice(0, 2)}</div>;
}
