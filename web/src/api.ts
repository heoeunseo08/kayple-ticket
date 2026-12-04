// API client: 타임아웃, 일시 오류 재시도, 토큰 자동 갱신(동시 요청 시 한 번만), 한국어 오류 메시지
export const BASE = 'https://ticket.recruit.kayple.com';

export type Status = 'ON_SALE' | 'SOLD_OUT' | 'COMING_SOON';
export interface Ticket {
  id: string; title: string; category: string; categoryName: string; venue: string;
  posterUrl: string | null; minPrice: number; status: Status; remaining: number;
  nextShowAt: string | null; rank?: number;
}
export interface Show { id: string; startsAt: string; price: number; remaining: number }
export interface TicketDetail extends Ticket {
  description: string; notice: string; maxPerOrder: number; saleOpensAt: string | null; shows: Show[];
}
export interface User { id: string; username: string; name: string; phone: string; createdAt: string }
export interface Reservation {
  id: string; status: 'CONFIRMED' | 'CANCELLED'; quantity: number; unitPrice: number; totalPrice: number;
  createdAt: string; cancelledAt: string | null;
  ticket: { id: string; title: string; category: string; venue: string; posterUrl: string | null };
  show: { id: string; startsAt: string };
}
interface AuthResponse {
  user?: User; accessToken: string; refreshToken: string; expiresIn: number; refreshExpiresIn: number;
}

export class ApiError extends Error {
  status: number; code: string; fields?: Record<string, string>; data: Record<string, unknown>;
  constructor(status: number, code: string, message: string, data: Record<string, unknown> = {}) {
    super(message);
    this.status = status; this.code = code; this.data = data;
    this.fields = data.fields as Record<string, string> | undefined;
  }
}

// ---------- 토큰 저장 ----------
const KEY = 'kayple.auth';
type Stored = { accessToken: string; refreshToken: string; user: User };
let session: Stored | null = (() => {
  try { return JSON.parse(localStorage.getItem(KEY) || 'null'); } catch { return null; }
})();
const listeners = new Set<() => void>();
export const getSession = () => session;
export const subscribe = (fn: () => void) => { listeners.add(fn); return () => { listeners.delete(fn); }; };
function setSession(s: Stored | null) {
  session = s;
  if (s) localStorage.setItem(KEY, JSON.stringify(s)); else localStorage.removeItem(KEY);
  listeners.forEach((l) => l());
}

// ---------- 저수준 요청 ----------
const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));
const RETRYABLE = new Set([429, 503, 504]);

async function raw(path: string, init: RequestInit & { timeout?: number } = {}) {
  const ctrl = new AbortController();
  const t = setTimeout(() => ctrl.abort(), init.timeout ?? 10000);
  try {
    return await fetch(BASE + path, { ...init, signal: ctrl.signal });
  } catch (e) {
    if ((e as Error).name === 'AbortError') throw new ApiError(0, 'TIMEOUT', '응답이 늦어지고 있어요. 잠시 뒤 다시 시도해 주세요.');
    throw new ApiError(0, 'NETWORK', '네트워크 연결을 확인해 주세요.');
  } finally { clearTimeout(t); }
}

async function parse(res: Response) {
  if (res.status === 204) return null;
  const text = await res.text();
  let data: Record<string, unknown> = {};
  try { data = text ? JSON.parse(text) : {}; } catch { /* 비JSON 응답 */ }
  if (!res.ok) {
    throw new ApiError(res.status, (data.error as string) || 'UNKNOWN',
      (data.message as string) || '잠시 문제가 생겼어요. 다시 시도해 주세요.', data);
  }
  return data;
}

/**
 * retry: 재시도해도 안전한 요청만 true (GET, 또는 Idempotency-Key 를 붙인 POST).
 * 503/504 는 "처리되지 않았음"이 보장되므로 재시도, 429 는 Retry-After 를 존중.
 */
async function request<T>(path: string, opts: { method?: string; body?: unknown; auth?: boolean; retry?: boolean; headers?: Record<string, string> } = {}): Promise<T> {
  const { method = 'GET', body, auth = false, retry = method === 'GET', headers = {} } = opts;
  const attempts = retry ? 3 : 1;
  let refreshed = false;
  for (let i = 0; ; i++) {
    const h: Record<string, string> = { ...headers };
    if (body !== undefined) h['Content-Type'] = 'application/json';
    if (auth) {
      if (!session) throw new ApiError(401, 'UNAUTHORIZED', '로그인이 필요해요.');
      h.Authorization = `Bearer ${session.accessToken}`;
    }
    try {
      const res = await raw(path, { method, headers: h, body: body !== undefined ? JSON.stringify(body) : undefined });
      if (RETRYABLE.has(res.status) && i < attempts - 1) {
        const ra = Number(res.headers.get('Retry-After'));
        await sleep(ra > 0 ? Math.min(ra, 5) * 1000 : 400 * 2 ** i);
        continue;
      }
      return (await parse(res)) as T;
    } catch (e) {
      if (e instanceof ApiError) {
        if (auth && e.status === 401 && (e.code === 'TOKEN_EXPIRED' || e.code === 'INVALID_TOKEN') && !refreshed) {
          refreshed = true;
          await refreshTokens();
          i--; // 갱신 후 재요청은 시도 횟수에 넣지 않음
          continue;
        }
        if ((e.code === 'TIMEOUT' || e.code === 'NETWORK') && i < attempts - 1) { await sleep(400 * 2 ** i); continue; }
      }
      throw e;
    }
  }
}

// 동시에 여러 요청이 만료돼도 refresh 는 한 번만
let refreshing: Promise<void> | null = null;
function refreshTokens() {
  if (!refreshing) {
    refreshing = (async () => {
      const cur = session;
      if (!cur) throw new ApiError(401, 'UNAUTHORIZED', '로그인이 필요해요.');
      try {
        const r = await request<AuthResponse>('/v1/auth/refresh', { method: 'POST', body: { refreshToken: cur.refreshToken }, retry: true });
        setSession({ ...cur, accessToken: r.accessToken, refreshToken: r.refreshToken });
      } catch (e) {
        if (e instanceof ApiError && e.status === 401) {
          setSession(null);
          throw new ApiError(401, 'SESSION_EXPIRED', '로그인이 만료됐어요. 다시 로그인해 주세요.');
        }
        throw e;
      }
    })().finally(() => { refreshing = null; });
  }
  return refreshing;
}

// ---------- 엔드포인트 ----------
export const api = {
  popular: () => request<{ items: Ticket[] }>('/v1/tickets/popular'),
  tickets: (cursor?: string | null, category?: string) => {
    const q = new URLSearchParams({ limit: '10' });
    if (cursor) q.set('cursor', cursor);
    if (category) q.set('category', category);
    return request<{ items: Ticket[]; nextCursor: string | null; total: number }>(`/v1/tickets?${q}`);
  },
  ticket: (id: string) => request<TicketDetail>(`/v1/tickets/${encodeURIComponent(id)}`),

  requestCode: (phone: string) => request<{ expiresIn: number; resendAfter: number }>('/v1/auth/phone/request', { method: 'POST', body: { phone } }),
  verifyCode: (phone: string, code: string) => request<{ verificationToken: string }>('/v1/auth/phone/verify', { method: 'POST', body: { phone, code } }),
  checkUsername: (username: string) => request<{ available: boolean }>(`/v1/auth/check-username?username=${encodeURIComponent(username)}`),

  async signup(b: { name: string; phone: string; username: string; password: string; verificationToken: string }) {
    const r = await request<AuthResponse>('/v1/auth/signup', { method: 'POST', body: b });
    setSession({ accessToken: r.accessToken, refreshToken: r.refreshToken, user: r.user! });
  },
  async login(username: string, password: string) {
    const r = await request<AuthResponse>('/v1/auth/login', { method: 'POST', body: { username, password } });
    setSession({ accessToken: r.accessToken, refreshToken: r.refreshToken, user: r.user! });
  },
  async logout() {
    const cur = session;
    setSession(null); // 서버 응답과 관계없이 화면은 바로 로그아웃
    if (cur) request('/v1/auth/logout', { method: 'POST', body: { refreshToken: cur.refreshToken } }).catch(() => {});
  },

  reserve: (b: { ticketId: string; showId: string; quantity: number }, idempotencyKey: string) =>
    request<Reservation>('/v1/reservations', { method: 'POST', body: b, auth: true, retry: true, headers: { 'Idempotency-Key': idempotencyKey } }),
  me: () => request<User>('/v1/me', { auth: true }),
  myReservations: () => request<{ items: Reservation[] }>('/v1/me/reservations', { auth: true }),
  reservation: (id: string) => request<Reservation>(`/v1/reservations/${encodeURIComponent(id)}`, { auth: true }),
};

// ---------- 표시 도우미 ----------
export const won = (n: number) => (n === 0 ? '무료' : `${n.toLocaleString('ko-KR')}원`);
export function kst(iso: string, withYear = false) {
  return new Intl.DateTimeFormat('ko-KR', {
    timeZone: 'Asia/Seoul', ...(withYear ? { year: 'numeric' } : {}), month: 'long', day: 'numeric', weekday: 'short', hour: '2-digit', minute: '2-digit', hour12: false,
  }).format(new Date(iso));
}
export const statusLabel: Record<Status, string> = { ON_SALE: '판매 중', SOLD_OUT: '매진', COMING_SOON: '오픈 예정' };

/** 01012345678 → 010-****-5678 */
export const maskPhone = (p: string) => (p.length === 11 ? `${p.slice(0, 3)}-****-${p.slice(7)}` : p);
/** UTC → 한국 날짜 2026.12.01 (앱과 같은 형식) */
export function kstDate(iso: string) {
  const d = new Date(new Date(iso).getTime() + 9 * 3600_000);
  const p = (n: number) => String(n).padStart(2, '0');
  return `${d.getUTCFullYear()}.${p(d.getUTCMonth() + 1)}.${p(d.getUTCDate())}`;
}
