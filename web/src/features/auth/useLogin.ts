import { useState } from 'react';
import type { ApiError } from '../../shared/api/client';
import { authApi } from './api';

/** 로그인: 성공하면 true */
export function useLogin() {
  const [error, setError] = useState('');
  const [busy, setBusy] = useState(false);

  const submit = async (username: string, password: string) => {
    if (!username || !password) { setError('아이디와 비밀번호를 입력해 주세요.'); return false; }
    setBusy(true); setError('');
    try {
      await authApi.login(username.trim(), password);
      return true;
    } catch (e) {
      const ae = e as ApiError;
      setError(ae.code === 'TOO_MANY_ATTEMPTS' && ae.data.retryAfter ? `${ae.message} (${ae.data.retryAfter}초 뒤 다시 시도)` : ae.message);
      return false;
    } finally { setBusy(false); }
  };

  return { error, busy, submit };
}
