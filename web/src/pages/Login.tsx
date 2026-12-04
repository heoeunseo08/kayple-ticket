import { useState, type FormEvent } from 'react';
import { Link, useLocation, useNavigate } from 'react-router-dom';
import { api, ApiError } from '../api';
import { Header } from '../ui';

export const safeFrom = (state: unknown) => {
  const f = (state as { from?: string } | null)?.from;
  return f && f.startsWith('/') && !f.startsWith('/login') && !f.startsWith('/signup') ? f : '/';
};

export default function Login() {
  const nav = useNavigate();
  const loc = useLocation();
  const from = safeFrom(loc.state);
  const [username, setU] = useState('');
  const [password, setP] = useState('');
  const [err, setErr] = useState('');
  const [busy, setBusy] = useState(false);

  const submit = async (e: FormEvent) => {
    e.preventDefault();
    if (!username || !password) { setErr('아이디와 비밀번호를 입력해 주세요.'); return; }
    setBusy(true); setErr('');
    try {
      await api.login(username.trim(), password);
      nav(from, { replace: true }); // 보던 화면으로 복귀
    } catch (e2) {
      const ae = e2 as ApiError;
      setErr(ae.code === 'TOO_MANY_ATTEMPTS' && ae.data.retryAfter ? `${ae.message} (${ae.data.retryAfter}초 뒤 다시 시도)` : ae.message);
    } finally { setBusy(false); }
  };

  return (
    <>
      <Header back title="로그인" />
      <main className="page">
        {from !== '/' && <p className="muted">예약하려면 로그인해 주세요. 로그인하면 보던 화면으로 돌아가요.</p>}
        <form className="form" onSubmit={submit}>
          <label>아이디<input value={username} onChange={(e) => setU(e.target.value)} autoComplete="username" autoCapitalize="none" /></label>
          <label>비밀번호<input type="password" value={password} onChange={(e) => setP(e.target.value)} autoComplete="current-password" /></label>
          {err && <p className="err">{err}</p>}
          <button className="btn full" disabled={busy}>{busy ? '로그인 중…' : '로그인'}</button>
        </form>
        <p className="center muted">아직 회원이 아니신가요? <Link to="/signup" replace state={{ from }} className="link">회원가입</Link></p>
      </main>
    </>
  );
}
