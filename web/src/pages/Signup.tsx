import { useEffect, useState, type FormEvent } from 'react';
import { useLocation, useNavigate } from 'react-router-dom';
import { api, ApiError } from '../api';
import { Header } from '../ui';
import { safeFrom } from './Login';

const reName = (v: string) => v.trim().length >= 2 && v.trim().length <= 20;
const rePhone = (v: string) => /^010\d{8}$/.test(v);
const reUser = (v: string) => /^[a-z][a-z0-9]{3,19}$/.test(v);
const rePw = (v: string) => v.length >= 8 && v.length <= 64 && /[A-Za-z]/.test(v) && /\d/.test(v);

export default function Signup() {
  const nav = useNavigate();
  const from = safeFrom(useLocation().state);
  const [name, setName] = useState('');
  const [phone, setPhone] = useState('');
  const [code, setCode] = useState('');
  const [sent, setSent] = useState(false);
  const [resendIn, setResendIn] = useState(0);
  const [vtoken, setVtoken] = useState('');
  const [username, setUsername] = useState('');
  const [userOk, setUserOk] = useState<boolean | null>(null);
  const [password, setPassword] = useState('');
  const [password2, setPassword2] = useState('');
  const [fieldErr, setFieldErr] = useState<Record<string, string>>({});
  const [err, setErr] = useState('');
  const [busy, setBusy] = useState('');

  useEffect(() => {
    if (resendIn <= 0) return;
    const t = setTimeout(() => setResendIn((s) => s - 1), 1000);
    return () => clearTimeout(t);
  }, [resendIn]);

  // 아이디 중복 확인 (입력 멈추고 0.5초 뒤)
  useEffect(() => {
    setUserOk(null);
    if (!reUser(username)) return;
    const t = setTimeout(() => {
      api.checkUsername(username).then((r) => setUserOk(r.available)).catch(() => setUserOk(null));
    }, 500);
    return () => clearTimeout(t);
  }, [username]);

  const fe = (k: string, m: string) => setFieldErr((p) => ({ ...p, [k]: m }));

  const requestCode = async () => {
    if (!rePhone(phone)) { fe('phone', '010으로 시작하는 숫자 11자리를 입력해 주세요.'); return; }
    setBusy('req'); fe('phone', '');
    try {
      const r = await api.requestCode(phone);
      setSent(true); setVtoken(''); setCode(''); setResendIn(r.resendAfter ?? 30);
    } catch (e) {
      const ae = e as ApiError;
      if (ae.code === 'RESEND_TOO_SOON') setResendIn(Number(ae.data.retryAfter) || 30);
      fe('phone', ae.fields?.phone ?? ae.message);
    } finally { setBusy(''); }
  };

  const verify = async () => {
    if (!/^\d{6}$/.test(code)) { fe('code', '인증번호 6자리를 입력해 주세요.'); return; }
    setBusy('verify'); fe('code', '');
    try {
      const r = await api.verifyCode(phone, code);
      setVtoken(r.verificationToken);
    } catch (e) {
      const ae = e as ApiError;
      fe('code', ae.code === 'CODE_MISMATCH' && ae.data.remainingAttempts !== undefined
        ? `인증번호가 맞지 않아요. (남은 횟수 ${ae.data.remainingAttempts}회)` : ae.message);
      if (ae.code === 'CODE_EXPIRED' || ae.code === 'TOO_MANY_ATTEMPTS') setSent(false);
    } finally { setBusy(''); }
  };

  const valid = reName(name) && !!vtoken && reUser(username) && userOk !== false && rePw(password) && password === password2;

  const submit = async (e: FormEvent) => {
    e.preventDefault();
    if (!valid) return;
    setBusy('signup'); setErr(''); setFieldErr({});
    try {
      await api.signup({ name: name.trim(), phone, username, password, verificationToken: vtoken });
      nav(from, { replace: true }); // 가입 = 로그인. 보던 화면으로 복귀
    } catch (e2) {
      const ae = e2 as ApiError;
      if (ae.fields) setFieldErr(ae.fields);
      if (ae.code === 'PHONE_NOT_VERIFIED' || ae.code === 'VERIFICATION_EXPIRED') { setVtoken(''); setSent(false); }
      setErr(ae.message);
    } finally { setBusy(''); }
  };

  return (
    <>
      <Header back title="회원가입" />
      <main className="page">
        <form className="form" onSubmit={submit}>
          <label>이름<input value={name} onChange={(e) => setName(e.target.value)} maxLength={20} placeholder="2~20자" /></label>
          {name && !reName(name) && <p className="hint err">이름은 2~20자로 입력해 주세요.</p>}
          {fieldErr.name && <p className="hint err">{fieldErr.name}</p>}

          <label>연락처
            <div className="inline">
              <input inputMode="numeric" value={phone} disabled={!!vtoken} placeholder="01012345678"
                onChange={(e) => { setPhone(e.target.value.replace(/\D/g, '').slice(0, 11)); setSent(false); setVtoken(''); }} />
              <button type="button" className="btn ghost sm" disabled={!!vtoken || busy === 'req' || resendIn > 0} onClick={requestCode}>
                {resendIn > 0 ? `재요청 ${resendIn}초` : sent ? '재요청' : '인증 요청'}
              </button>
            </div>
          </label>
          {fieldErr.phone && <p className="hint err">{fieldErr.phone}</p>}

          {sent && !vtoken && (
            <>
              <label>인증번호
                <div className="inline">
                  <input inputMode="numeric" value={code} maxLength={6} placeholder="6자리" onChange={(e) => setCode(e.target.value.replace(/\D/g, ''))} />
                  <button type="button" className="btn ghost sm" disabled={busy === 'verify'} onClick={verify}>확인</button>
                </div>
              </label>
              <p className="hint muted">테스트 인증번호는 000000 입니다.</p>
              {fieldErr.code && <p className="hint err">{fieldErr.code}</p>}
            </>
          )}
          {vtoken && <p className="hint ok">✓ 연락처 인증을 마쳤어요.</p>}

          <label>아이디<input value={username} autoCapitalize="none" onChange={(e) => setUsername(e.target.value.toLowerCase())} placeholder="영문 소문자로 시작, 4~20자" /></label>
          {username && !reUser(username) && <p className="hint err">영문 소문자로 시작하는 4~20자(영문 소문자, 숫자)로 입력해 주세요.</p>}
          {reUser(username) && userOk === true && <p className="hint ok">사용할 수 있는 아이디예요.</p>}
          {reUser(username) && userOk === false && <p className="hint err">이미 있는 아이디예요.</p>}
          {fieldErr.username && <p className="hint err">{fieldErr.username}</p>}

          <label>비밀번호<input type="password" value={password} onChange={(e) => setPassword(e.target.value)} autoComplete="new-password" placeholder="영문+숫자 8~64자" /></label>
          {password && !rePw(password) && <p className="hint err">영문과 숫자를 모두 넣어 8~64자로 입력해 주세요.</p>}
          {fieldErr.password && <p className="hint err">{fieldErr.password}</p>}
          <label>비밀번호 확인<input type="password" value={password2} onChange={(e) => setPassword2(e.target.value)} autoComplete="new-password" /></label>
          {password2 && password !== password2 && <p className="hint err">비밀번호가 같지 않아요.</p>}

          {err && <p className="err">{err}</p>}
          <button className="btn full" disabled={!valid || busy === 'signup'}>{busy === 'signup' ? '가입 중…' : '가입하기'}</button>
        </form>
      </main>
    </>
  );
}
