import type { FormEvent } from 'react';
import { useLocation, useNavigate } from 'react-router-dom';
import { Header } from '../shared/ui';
import { safeFrom } from '../features/auth/redirect';
import { useSignup } from '../features/auth/useSignup';
import { isValidName, isValidPassword, isValidUsername } from '../features/auth/validators';

export default function SignupPage() {
  const nav = useNavigate();
  const from = safeFrom(useLocation().state);
  const s = useSignup();
  const { form, fieldErrors: fe } = s;

  const submit = async (e: FormEvent) => {
    e.preventDefault();
    if (await s.submit()) nav(from, { replace: true }); // 가입 = 로그인. 보던 화면으로 복귀
  };

  return (
    <>
      <Header back title="회원가입" />
      <main className="page">
        <form className="form" onSubmit={submit}>
          <label>이름<input value={form.name} onChange={(e) => s.setField('name', e.target.value)} maxLength={20} placeholder="2~20자" /></label>
          {form.name && !isValidName(form.name) && <p className="hint err">이름은 2~20자로 입력해 주세요.</p>}
          {fe.name && <p className="hint err">{fe.name}</p>}

          <label>연락처
            <div className="inline">
              <input inputMode="numeric" value={form.phone} disabled={s.verified} placeholder="01012345678" onChange={(e) => s.setField('phone', e.target.value)} />
              <button type="button" className="btn ghost sm" disabled={s.verified || s.busy === 'req' || s.resendIn > 0} onClick={s.requestCode}>
                {s.resendIn > 0 ? `재요청 ${s.resendIn}초` : s.sent ? '재요청' : '인증 요청'}
              </button>
            </div>
          </label>
          {fe.phone && <p className="hint err">{fe.phone}</p>}

          {s.sent && !s.verified && (
            <>
              <label>인증번호
                <div className="inline">
                  <input inputMode="numeric" value={form.code} maxLength={6} placeholder="6자리" onChange={(e) => s.setField('code', e.target.value)} />
                  <button type="button" className="btn ghost sm" disabled={s.busy === 'verify'} onClick={s.verify}>확인</button>
                </div>
              </label>
              <p className="hint muted">테스트 인증번호는 000000 입니다.</p>
              {fe.code && <p className="hint err">{fe.code}</p>}
            </>
          )}
          {s.verified && <p className="hint ok">✓ 연락처 인증을 마쳤어요.</p>}

          <label>아이디<input value={form.username} autoCapitalize="none" onChange={(e) => s.setField('username', e.target.value)} placeholder="영문 소문자로 시작, 4~20자" /></label>
          {form.username && !isValidUsername(form.username) && <p className="hint err">영문 소문자로 시작하는 4~20자(영문 소문자, 숫자)로 입력해 주세요.</p>}
          {isValidUsername(form.username) && s.usernameAvailable === true && <p className="hint ok">사용할 수 있는 아이디예요.</p>}
          {isValidUsername(form.username) && s.usernameAvailable === false && <p className="hint err">이미 있는 아이디예요.</p>}
          {fe.username && <p className="hint err">{fe.username}</p>}

          <label>비밀번호<input type="password" value={form.password} onChange={(e) => s.setField('password', e.target.value)} autoComplete="new-password" placeholder="영문+숫자 8~64자" /></label>
          {form.password && !isValidPassword(form.password) && <p className="hint err">영문과 숫자를 모두 넣어 8~64자로 입력해 주세요.</p>}
          {fe.password && <p className="hint err">{fe.password}</p>}
          <label>비밀번호 확인<input type="password" value={form.password2} onChange={(e) => s.setField('password2', e.target.value)} autoComplete="new-password" /></label>
          {form.password2 && form.password !== form.password2 && <p className="hint err">비밀번호가 같지 않아요.</p>}

          {s.error && <p className="err">{s.error}</p>}
          <button className="btn full" disabled={!s.valid || s.busy === 'signup'}>{s.busy === 'signup' ? '가입 중…' : '가입하기'}</button>
        </form>
      </main>
    </>
  );
}
