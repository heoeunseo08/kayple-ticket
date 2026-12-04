/** 로그인·가입 뒤 돌아갈 곳. 바깥 주소나 로그인 화면 자체로는 보내지 않는다 */
export const safeFrom = (state: unknown) => {
  const f = (state as { from?: string } | null)?.from;
  return f && f.startsWith('/') && !f.startsWith('/login') && !f.startsWith('/signup') ? f : '/';
};
