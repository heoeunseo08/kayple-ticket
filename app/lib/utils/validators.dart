/// 회원가입·인증 입력 규칙 (API 문서의 회원가입 입력 규칙과 같음)
final _rePhone = RegExp(r'^010\d{8}$');
final _reUser = RegExp(r'^[a-z][a-z0-9]{3,19}$');
final _reCode = RegExp(r'^\d{6}$');

/// 숫자만 11자리, 010으로 시작
bool isValidPhone(String v) => _rePhone.hasMatch(v);

/// 영문 소문자로 시작하는 4~20자(영문 소문자, 숫자)
bool isValidUsername(String v) => _reUser.hasMatch(v);

/// 영문과 숫자를 모두 넣어 8~64자
bool isValidPassword(String v) =>
    v.length >= 8 && v.length <= 64 && RegExp(r'[A-Za-z]').hasMatch(v) && RegExp(r'\d').hasMatch(v);

/// 2~20자 (앞뒤 공백 제외)
bool isValidName(String v) {
  final n = v.trim().length;
  return n >= 2 && n <= 20;
}

/// 인증번호 6자리 숫자
bool isValidCode(String v) => _reCode.hasMatch(v);
