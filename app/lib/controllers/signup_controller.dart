import 'dart:async';
import '../services/api_client.dart';
import '../utils/validators.dart';
import 'base_controller.dart';

/// 회원가입: 연락처 인증(요청·재요청 대기·확인) → 아이디 중복 확인 → 가입
class SignupController extends BaseController {
  bool codeSent = false;
  int resendIn = 0;
  String? verificationToken;
  bool? usernameAvailable;
  Map<String, String> fieldErrors = {};
  String? error;
  String busy = ''; // '', 'req', 'verify', 'signup'
  Timer? _timer, _debounce;
  String _lastUsername = '';

  bool get verified => verificationToken != null;

  bool canSubmit({required String name, required String username, required String password, required String password2}) =>
      isValidName(name) &&
      verified &&
      isValidUsername(username) &&
      usernameAvailable != false &&
      isValidPassword(password) &&
      password == password2;

  /// 연락처를 고치면 인증을 처음부터
  void phoneChanged() {
    codeSent = false;
    verificationToken = null;
    update();
  }

  void _startResend(int sec) {
    _timer?.cancel();
    resendIn = sec;
    update();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (disposed) return t.cancel();
      resendIn--;
      if (resendIn <= 0) t.cancel();
      update();
    });
  }

  Future<void> requestCode(String phone) async {
    if (!isValidPhone(phone)) {
      fieldErrors['phone'] = '010으로 시작하는 숫자 11자리를 입력해 주세요.';
      update();
      return;
    }
    busy = 'req';
    fieldErrors.remove('phone');
    update();
    try {
      final after = await Api.requestCode(phone);
      codeSent = true;
      verificationToken = null;
      _startResend(after);
    } on ApiError catch (e) {
      if (e.code == 'RESEND_TOO_SOON') _startResend((e.data['retryAfter'] as num?)?.toInt() ?? 30);
      fieldErrors['phone'] = e.fields['phone'] ?? e.message;
    } finally {
      busy = '';
      update();
    }
  }

  Future<void> verify(String phone, String code) async {
    if (!isValidCode(code)) {
      fieldErrors['code'] = '인증번호 6자리를 입력해 주세요.';
      update();
      return;
    }
    busy = 'verify';
    fieldErrors.remove('code');
    update();
    try {
      verificationToken = await Api.verifyCode(phone, code);
    } on ApiError catch (e) {
      fieldErrors['code'] = e.code == 'CODE_MISMATCH' && e.data['remainingAttempts'] != null
          ? '인증번호가 맞지 않아요. (남은 횟수 ${e.data['remainingAttempts']}회)'
          : e.message;
      if (e.code == 'CODE_EXPIRED' || e.code == 'TOO_MANY_ATTEMPTS') codeSent = false;
    } finally {
      busy = '';
      update();
    }
  }

  /// 입력을 멈추고 0.5초 뒤 중복 확인
  void usernameChanged(String v) {
    _lastUsername = v;
    usernameAvailable = null;
    update();
    _debounce?.cancel();
    if (!isValidUsername(v)) return;
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      try {
        final ok = await Api.checkUsername(v);
        if (_lastUsername == v) {
          usernameAvailable = ok;
          update();
        }
      } catch (_) {}
    });
  }

  /// 가입 = 로그인. 성공하면 true.
  Future<bool> submit({required String name, required String phone, required String username, required String password, required String password2}) async {
    if (!canSubmit(name: name, username: username, password: password, password2: password2)) return false;
    busy = 'signup';
    error = null;
    fieldErrors = {};
    update();
    try {
      await Api.signup({'name': name.trim(), 'phone': phone, 'username': username, 'password': password, 'verificationToken': verificationToken!});
      return true;
    } on ApiError catch (e) {
      fieldErrors = e.fields;
      error = e.message;
      if (e.code == 'PHONE_NOT_VERIFIED' || e.code == 'VERIFICATION_EXPIRED') {
        verificationToken = null;
        codeSent = false;
      }
      return false;
    } finally {
      busy = '';
      update();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _debounce?.cancel();
    super.dispose();
  }
}
