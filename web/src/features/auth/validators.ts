// 회원가입 입력 규칙 (API 문서의 회원가입 입력 규칙과 같음, 앱 utils/validators.dart 와 같음)
export const isValidName = (v: string) => v.trim().length >= 2 && v.trim().length <= 20;
export const isValidPhone = (v: string) => /^010\d{8}$/.test(v);
export const isValidUsername = (v: string) => /^[a-z][a-z0-9]{3,19}$/.test(v);
export const isValidPassword = (v: string) => v.length >= 8 && v.length <= 64 && /[A-Za-z]/.test(v) && /\d/.test(v);
export const isValidCode = (v: string) => /^\d{6}$/.test(v);
