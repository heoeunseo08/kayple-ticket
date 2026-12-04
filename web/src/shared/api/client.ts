// 통신 공통: 타임아웃, 일시 오류 재시도, 토큰 자동 갱신(동시 요청 시 한 번만), 한국어 오류 메시지
// 기능별 api.ts(features/*/api.ts)는 이 request 만 쓴다.
import { getSession, setSession } from './session';

export const BASE = 'https://ticket.recruit.kayple.com';

interface TokenResponse { accessToken: string; refreshToken: string }

export class ApiError extends Error {
  status: number; code: string; fields?: Record<string, string>; data: Record<string, unknown>;
  constructor(status: number, code: string, message: string, data: Record<string, unknown> = {}) {
    super(message);
    this.status = status; this.code = code; this.data = data;
    this.fields = data.fields as Record<string, string> | undefined;
  }
}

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
export async function request<T>(path: string, opts: { method?: string; body?: unknown; auth?: boolean; retry?: boolean; headers?: Record<string, string> } = {}): Promise<T> {
  const { method = 'GET', body, auth = false, retry = method === 'GET', headers = {} } = opts;
  const attempts = retry ? 3 : 1;
  let refreshed = false;
  for (let i = 0; ; i++) {
    const h: Record<string, string> = { ...headers };
    if (body !== undefined) h['Content-Type'] = 'application/json';
    if (auth) {
      const session = getSession();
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
      const cur = getSession();
      if (!cur) throw new ApiError(401, 'UNAUTHORIZED', '로그인이 필요해요.');
      try {
        const r = await request<TokenResponse>('/v1/auth/refresh', { method: 'POST', body: { refreshToken: cur.refreshToken }, retry: true });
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

