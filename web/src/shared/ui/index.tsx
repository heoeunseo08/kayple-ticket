// 공통 UI: 머리줄, 로딩, 오류, 상태 배지, 포스터, 프로필 아이콘
import { Link, useNavigate } from 'react-router-dom';
import type { ReactNode } from 'react';
import type { Status } from '../../features/tickets/types';
import { statusLabel } from '../lib/format';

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

/** 내 프로필 아이콘 (Figma 앱바의 icon/profile 과 같은 SVG) */
const PROFILE_ICON_PATHS = (
  <>
    <circle cx="12" cy="8" r="4" stroke="currentColor" strokeWidth="2" />
    <path d="M4 21c0-4.4 3.6-7 8-7s8 2.6 8 7" stroke="currentColor" strokeWidth="2" strokeLinecap="round" />
  </>
);
export function ProfileLink() {
  return (
    <Link to="/profile" className="icon-link" aria-label="내 프로필" title="내 프로필">
      <svg width="24" height="24" viewBox="0 0 24 24" fill="none" aria-hidden="true">{PROFILE_ICON_PATHS}</svg>
    </Link>
  );
}
