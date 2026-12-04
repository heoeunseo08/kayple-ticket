// 로그인 상태 저장소: localStorage 에 보관하고, 바뀌면 구독자(useSession)에게 알린다
import { useSyncExternalStore } from 'react';
import type { User } from '../../features/auth/types';

export type Stored = { accessToken: string; refreshToken: string; user: User };

const KEY = 'kayple.auth';
let session: Stored | null = (() => {
  try { return JSON.parse(localStorage.getItem(KEY) || 'null'); } catch { return null; }
})();
const listeners = new Set<() => void>();

export const getSession = () => session;
export const subscribe = (fn: () => void) => { listeners.add(fn); return () => { listeners.delete(fn); }; };
export function setSession(s: Stored | null) {
  session = s;
  if (s) localStorage.setItem(KEY, JSON.stringify(s)); else localStorage.removeItem(KEY);
  listeners.forEach((l) => l());
}

/** 컴포넌트에서 로그인 상태를 구독 */
export const useSession = () => useSyncExternalStore(subscribe, getSession);
