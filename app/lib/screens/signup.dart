import 'dart:async';
import 'package:flutter/material.dart';
import '../theme.dart';
import '../api.dart';

final _rePhone = RegExp(r'^010\d{8}$');
final _reUser = RegExp(r'^[a-z][a-z0-9]{3,19}$');
bool _rePw(String v) => v.length >= 8 && v.length <= 64 && RegExp(r'[A-Za-z]').hasMatch(v) && RegExp(r'\d').hasMatch(v);

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupState();
}

class _SignupState extends State<SignupScreen> {
  final name = TextEditingController(), phone = TextEditingController(), code = TextEditingController(),
      username = TextEditingController(), pw = TextEditingController(), pw2 = TextEditingController();
  bool sent = false;
  int resendIn = 0;
  Timer? _timer, _debounce;
  String? vtoken;
  bool? userOk;
  Map<String, String> fe = {};
  String? err;
  String busy = '';

  @override
  void dispose() {
    _timer?.cancel();
    _debounce?.cancel();
    super.dispose();
  }

  void _startResend(int sec) {
    _timer?.cancel();
    setState(() => resendIn = sec);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => resendIn--);
      if (resendIn <= 0) t.cancel();
    });
  }

  Future<void> _requestCode() async {
    if (!_rePhone.hasMatch(phone.text)) { setState(() => fe['phone'] = '010으로 시작하는 숫자 11자리를 입력해 주세요.'); return; }
    setState(() { busy = 'req'; fe.remove('phone'); });
    try {
      final after = await Api.requestCode(phone.text);
      setState(() { sent = true; vtoken = null; code.clear(); });
      _startResend(after);
    } on ApiError catch (e) {
      if (e.code == 'RESEND_TOO_SOON') _startResend((e.data['retryAfter'] as num?)?.toInt() ?? 30);
      setState(() => fe['phone'] = e.fields['phone'] ?? e.message);
    } finally {
      if (mounted) setState(() => busy = '');
    }
  }

  Future<void> _verify() async {
    if (!RegExp(r'^\d{6}$').hasMatch(code.text)) { setState(() => fe['code'] = '인증번호 6자리를 입력해 주세요.'); return; }
    setState(() { busy = 'verify'; fe.remove('code'); });
    try {
      final t = await Api.verifyCode(phone.text, code.text);
      setState(() => vtoken = t);
    } on ApiError catch (e) {
      setState(() {
        fe['code'] = e.code == 'CODE_MISMATCH' && e.data['remainingAttempts'] != null
            ? '인증번호가 맞지 않아요. (남은 횟수 ${e.data['remainingAttempts']}회)' : e.message;
        if (e.code == 'CODE_EXPIRED' || e.code == 'TOO_MANY_ATTEMPTS') sent = false;
      });
    } finally {
      if (mounted) setState(() => busy = '');
    }
  }

  void _onUsername(String v) {
    setState(() => userOk = null);
    _debounce?.cancel();
    if (!_reUser.hasMatch(v)) return;
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      try {
        final ok = await Api.checkUsername(v);
        if (mounted && username.text == v) setState(() => userOk = ok);
      } catch (_) {}
    });
  }

  bool get valid {
    final n = name.text.trim().length;
    return n >= 2 && n <= 20 && vtoken != null && _reUser.hasMatch(username.text) && userOk != false && _rePw(pw.text) && pw.text == pw2.text;
  }

  Future<void> _submit() async {
    if (!valid) return;
    setState(() { busy = 'signup'; err = null; fe = {}; });
    try {
      await Api.signup({'name': name.text.trim(), 'phone': phone.text, 'username': username.text, 'password': pw.text, 'verificationToken': vtoken!});
      if (mounted) Navigator.pop(context, true);
    } on ApiError catch (e) {
      setState(() {
        fe = e.fields;
        err = e.message;
        if (e.code == 'PHONE_NOT_VERIFIED' || e.code == 'VERIFICATION_EXPIRED') { vtoken = null; sent = false; }
      });
    } finally {
      if (mounted) setState(() => busy = '');
    }
  }

  Widget _hint(String? text, {bool ok = false}) => text == null
      ? const SizedBox.shrink()
      : Padding(padding: const EdgeInsets.only(top: 4, left: 4),
          child: Text(text, style: TextStyle(fontSize: 13, color: ok ? AppColors.ok : AppColors.error)));

  @override
  Widget build(BuildContext context) {
    final nameLen = name.text.trim().length;
    return Scaffold(
      appBar: AppBar(title: const Text('회원가입')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: name, decoration: const InputDecoration(labelText: '이름', hintText: '2~20자'), maxLength: 20, onChanged: (_) => setState(() {})),
        _hint(name.text.isNotEmpty && (nameLen < 2 || nameLen > 20) ? '이름은 2~20자로 입력해 주세요.' : fe['name']),
        const SizedBox(height: 8),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: TextField(
            controller: phone,
            enabled: vtoken == null,
            keyboardType: TextInputType.number,
            maxLength: 11,
            decoration: const InputDecoration(labelText: '연락처', hintText: '01012345678', counterText: ''),
            onChanged: (v) {
              final digits = v.replaceAll(RegExp(r'\D'), '');
              if (digits != v) phone.value = TextEditingValue(text: digits, selection: TextSelection.collapsed(offset: digits.length));
              setState(() { sent = false; vtoken = null; });
            },
          )),
          const SizedBox(width: 8),
          SizedBox(height: 52, child: OutlinedButton(
            onPressed: vtoken != null || busy == 'req' || resendIn > 0 ? null : _requestCode,
            child: Text(resendIn > 0 ? '재요청 $resendIn초' : sent ? '재요청' : '인증 요청'),
          )),
        ]),
        _hint(fe['phone']),
        if (sent && vtoken == null) ...[
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(controller: code, keyboardType: TextInputType.number, maxLength: 6,
                decoration: const InputDecoration(labelText: '인증번호', hintText: '6자리', counterText: ''))),
            const SizedBox(width: 8),
            SizedBox(height: 52, child: OutlinedButton(onPressed: busy == 'verify' ? null : _verify, child: const Text('확인'))),
          ]),
          const Padding(padding: EdgeInsets.only(top: 4, left: 4), child: Text('테스트 인증번호는 000000 입니다.', style: TextStyle(fontSize: 13, color: AppColors.muted))),
          _hint(fe['code']),
        ],
        if (vtoken != null) _hint('✓ 연락처 인증을 마쳤어요.', ok: true),
        const SizedBox(height: 16),
        TextField(controller: username, autocorrect: false,
            decoration: const InputDecoration(labelText: '아이디', hintText: '영문 소문자로 시작, 4~20자'),
            onChanged: (v) {
              final lower = v.toLowerCase();
              if (lower != v) username.value = TextEditingValue(text: lower, selection: TextSelection.collapsed(offset: lower.length));
              _onUsername(lower);
            }),
        if (username.text.isNotEmpty && !_reUser.hasMatch(username.text)) _hint('영문 소문자로 시작하는 4~20자(영문 소문자, 숫자)로 입력해 주세요.'),
        if (userOk == true) _hint('사용할 수 있는 아이디예요.', ok: true),
        if (userOk == false) _hint('이미 있는 아이디예요.'),
        _hint(fe['username']),
        const SizedBox(height: 16),
        TextField(controller: pw, obscureText: true, decoration: const InputDecoration(labelText: '비밀번호', hintText: '영문+숫자 8~64자'), onChanged: (_) => setState(() {})),
        if (pw.text.isNotEmpty && !_rePw(pw.text)) _hint('영문과 숫자를 모두 넣어 8~64자로 입력해 주세요.'),
        _hint(fe['password']),
        const SizedBox(height: 16),
        TextField(controller: pw2, obscureText: true, decoration: const InputDecoration(labelText: '비밀번호 확인'), onChanged: (_) => setState(() {})),
        if (pw2.text.isNotEmpty && pw.text != pw2.text) _hint('비밀번호가 같지 않아요.'),
        if (err != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(err!, style: const TextStyle(color: AppColors.error))),
        const SizedBox(height: 20),
        FilledButton(onPressed: valid && busy != 'signup' ? _submit : null, child: Text(busy == 'signup' ? '가입 중…' : '가입하기')),
      ]),
    );
  }
}

// 테스트에서 가입 입력 규칙을 확인하려고 공개한 함수 (화면 동작은 위의 규칙 그대로)
@visibleForTesting
bool isValidPhone(String v) => _rePhone.hasMatch(v);
@visibleForTesting
bool isValidUsername(String v) => _reUser.hasMatch(v);
@visibleForTesting
bool isValidPassword(String v) => _rePw(v);
