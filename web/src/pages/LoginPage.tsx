import { useState, type FormEvent } from 'react';
import { Link, useLocation, useNavigate } from 'react-router-dom';
import { Header } from '../shared/ui';
import { safeFrom } from '../features/auth/redirect';
import { useLogin } from '../features/auth/useLogin';

export default function LoginPage() {
  const nav = useNavigate();
  const from = safeFrom(useLocation().state);
  const [username, setU] = useState('');
  const [password, setP] = useState('');
  const login = useLogin();

  const submit = async (e: FormEvent) => {
    e.preventDefault();
    if (await login.submit(username, password)) nav(from, { replace: true }); // 보던 화면으로 복귀
  };

  return (
    <>
      <Header back title="로그인" />
      <main className="page">
        {from !== '/' && <p className="muted">예약하려면 로그인해 주세요. 로그인하면 보던 화면으로 돌아가요.</p>}
        <form className="form" onSubmit={submit}>
          <label>아이디<input value={username} onChange={(e) => setU(e.target.value)} autoComplete="username" autoCapitalize="none" /></label>
          <label>비밀번호<input type="password" value={password} onChange={(e) => setP(e.target.value)} autoComplete="current-password" /></label>
          {login.error && <p className="err">{login.error}</p>}
          <button className="btn full" disabled={login.busy}>{login.busy ? '로그인 중…' : '로그인'}</button>
        </form>
        <p className="center muted">아직 회원이 아니신가요? <Link to="/signup" replace state={{ from }} className="link">회원가입</Link></p>
      </main>
    </>
  );
}
