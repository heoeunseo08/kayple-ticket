import { request } from '../../shared/api/client';
import { getSession, setSession } from '../../shared/api/session';
import type { AuthResponse, User } from './types';

const saveLogin = (r: AuthResponse) => setSession({ accessToken: r.accessToken, refreshToken: r.refreshToken, user: r.user });

export const authApi = {
  requestCode: (phone: string) => request<{ expiresIn: number; resendAfter: number }>('/v1/auth/phone/request', { method: 'POST', body: { phone } }),
  verifyCode: (phone: string, code: string) => request<{ verificationToken: string }>('/v1/auth/phone/verify', { method: 'POST', body: { phone, code } }),
  checkUsername: (username: string) => request<{ available: boolean }>(`/v1/auth/check-username?username=${encodeURIComponent(username)}`),
  async signup(b: { name: string; phone: string; username: string; password: string; verificationToken: string }) {
    saveLogin(await request<AuthResponse>('/v1/auth/signup', { method: 'POST', body: b }));
  },
  async login(username: string, password: string) {
    saveLogin(await request<AuthResponse>('/v1/auth/login', { method: 'POST', body: { username, password } }));
  },
  async logout() {
    const cur = getSession();
    setSession(null); // 서버 응답과 관계없이 화면은 바로 로그아웃
    if (cur) request('/v1/auth/logout', { method: 'POST', body: { refreshToken: cur.refreshToken } }).catch(() => {});
  },
  me: () => request<User>('/v1/me', { auth: true }),
};
