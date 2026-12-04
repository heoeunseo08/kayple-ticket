import { useEffect, useState } from 'react';
import type { ApiError } from '../../shared/api/client';
import { authApi } from './api';
import { isValidCode, isValidName, isValidPassword, isValidPhone, isValidUsername } from './validators';

/** 회원가입: 연락처 인증(요청·재요청 대기·확인) → 아이디 중복 확인 → 가입. 성공하면 submit 이 true */
export function useSignup() {
  const [form, setForm] = useState({ name: '', phone: '', code: '', username: '', password: '', password2: '' });
  const [sent, setSent] = useState(false);
  const [resendIn, setResendIn] = useState(0);
  const [vtoken, setVtoken] = useState('');
  const [usernameAvailable, setUsernameAvailable] = useState<boolean | null>(null);
  const [fieldErrors, setFieldErrors] = useState<Record<string, string>>({});
  const [error, setError] = useState('');
  const [busy, setBusy] = useState(''); // '', 'req', 'verify', 'signup'

  useEffect(() => {
    if (resendIn <= 0) return;
    const t = setTimeout(() => setResendIn((s) => s - 1), 1000);
    return () => clearTimeout(t);
  }, [resendIn]);

  // 아이디 중복 확인 (입력 멈추고 0.5초 뒤)
  useEffect(() => {
    setUsernameAvailable(null);
    if (!isValidUsername(form.username)) return;
    const t = setTimeout(() => {
      authApi.checkUsername(form.username).then((r) => setUsernameAvailable(r.available)).catch(() => setUsernameAvailable(null));
    }, 500);
    return () => clearTimeout(t);
  }, [form.username]);

  const fieldError = (k: string, m: string) => setFieldErrors((p) => ({ ...p, [k]: m }));

  const setField = (k: keyof typeof form, v: string) => {
    if (k === 'phone') {
      v = v.replace(/\D/g, '').slice(0, 11);
      setSent(false); setVtoken(''); // 연락처를 고치면 인증을 처음부터
    }
    if (k === 'code') v = v.replace(/\D/g, '');
    if (k === 'username') v = v.toLowerCase();
    setForm((f) => ({ ...f, [k]: v }));
  };

  const requestCode = async () => {
    if (!isValidPhone(form.phone)) { fieldError('phone', '010으로 시작하는 숫자 11자리를 입력해 주세요.'); return; }
    setBusy('req'); fieldError('phone', '');
    try {
      const r = await authApi.requestCode(form.phone);
      setSent(true); setVtoken(''); setForm((f) => ({ ...f, code: '' })); setResendIn(r.resendAfter ?? 30);
    } catch (e) {
      const ae = e as ApiError;
      if (ae.code === 'RESEND_TOO_SOON') setResendIn(Number(ae.data.retryAfter) || 30);
      fieldError('phone', ae.fields?.phone ?? ae.message);
    } finally { setBusy(''); }
  };

  const verify = async () => {
    if (!isValidCode(form.code)) { fieldError('code', '인증번호 6자리를 입력해 주세요.'); return; }
    setBusy('verify'); fieldError('code', '');
    try {
      const r = await authApi.verifyCode(form.phone, form.code);
      setVtoken(r.verificationToken);
    } catch (e) {
      const ae = e as ApiError;
      fieldError('code', ae.code === 'CODE_MISMATCH' && ae.data.remainingAttempts !== undefined
        ? `인증번호가 맞지 않아요. (남은 횟수 ${ae.data.remainingAttempts}회)` : ae.message);
      if (ae.code === 'CODE_EXPIRED' || ae.code === 'TOO_MANY_ATTEMPTS') setSent(false);
    } finally { setBusy(''); }
  };

  const valid = isValidName(form.name) && !!vtoken && isValidUsername(form.username) && usernameAvailable !== false
    && isValidPassword(form.password) && form.password === form.password2;

  const submit = async () => {
    if (!valid) return false;
    setBusy('signup'); setError(''); setFieldErrors({});
    try {
      await authApi.signup({ name: form.name.trim(), phone: form.phone, username: form.username, password: form.password, verificationToken: vtoken });
      return true;
    } catch (e) {
      const ae = e as ApiError;
      if (ae.fields) setFieldErrors(ae.fields);
      if (ae.code === 'PHONE_NOT_VERIFIED' || ae.code === 'VERIFICATION_EXPIRED') { setVtoken(''); setSent(false); }
      setError(ae.message);
      return false;
    } finally { setBusy(''); }
  };

  return {
    form, setField, sent, resendIn, verified: !!vtoken, usernameAvailable, fieldErrors, error, busy, valid,
    requestCode, verify, submit,
  };
}
