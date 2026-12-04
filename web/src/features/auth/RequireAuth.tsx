import type { ReactElement } from 'react';
import { Navigate, useLocation } from 'react-router-dom';
import { useSession } from '../../shared/api/session';

/** 로그인이 필요한 화면. 로그인하지 않았으면 로그인 화면으로 보내고, 끝나면 이 화면으로 돌아온다 */
export function RequireAuth({ children }: { children: ReactElement }) {
  const s = useSession();
  const loc = useLocation();
  if (!s) return <Navigate to="/login" replace state={{ from: loc.pathname + loc.search }} />;
  return children;
}
