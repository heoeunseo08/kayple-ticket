import 'package:flutter/material.dart';
import '../controllers/signup_controller.dart';
import '../theme.dart';
import '../utils/validators.dart';

/// View: 회원가입. 성공하면 Navigator.pop(true) (가입 = 로그인)
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final c = SignupController();
  final name = TextEditingController(), phone = TextEditingController(), code = TextEditingController(),
      username = TextEditingController(), pw = TextEditingController(), pw2 = TextEditingController();

  @override
  void dispose() {
    c.dispose();
    for (final t in [name, phone, code, username, pw, pw2]) {
      t.dispose();
    }
    super.dispose();
  }

  bool get _valid => c.canSubmit(name: name.text, username: username.text, password: pw.text, password2: pw2.text);

  Future<void> _submit() async {
    final ok = await c.submit(name: name.text, phone: phone.text, username: username.text, password: pw.text, password2: pw2.text);
    if (ok && mounted) Navigator.pop(context, true);
  }

  Future<void> _requestCode() async {
    await c.requestCode(phone.text);
    if (c.codeSent) code.clear();
  }

  Widget _hint(String? text, {bool ok = false}) => text == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 4, left: 4),
          child: Text(text, style: TextStyle(fontSize: 13, color: ok ? AppColors.ok : AppColors.error)),
        );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('회원가입')),
      body: ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          final fe = c.fieldErrors;
          return ListView(padding: const EdgeInsets.all(16), children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: '이름', hintText: '2~20자'), maxLength: 20, onChanged: (_) => setState(() {})),
            _hint(name.text.isNotEmpty && !isValidName(name.text) ? '이름은 2~20자로 입력해 주세요.' : fe['name']),
            const SizedBox(height: 8),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: TextField(
                  controller: phone,
                  enabled: !c.verified,
                  keyboardType: TextInputType.number,
                  maxLength: 11,
                  decoration: const InputDecoration(labelText: '연락처', hintText: '01012345678', counterText: ''),
                  onChanged: (v) {
                    final digits = v.replaceAll(RegExp(r'\D'), '');
                    if (digits != v) phone.value = TextEditingValue(text: digits, selection: TextSelection.collapsed(offset: digits.length));
                    c.phoneChanged();
                  },
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 52,
                child: OutlinedButton(
                  onPressed: c.verified || c.busy == 'req' || c.resendIn > 0 ? null : _requestCode,
                  child: Text(c.resendIn > 0 ? '재요청 ${c.resendIn}초' : c.codeSent ? '재요청' : '인증 요청'),
                ),
              ),
            ]),
            _hint(fe['phone']),
            if (c.codeSent && !c.verified) ...[
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: TextField(controller: code, keyboardType: TextInputType.number, maxLength: 6,
                      decoration: const InputDecoration(labelText: '인증번호', hintText: '6자리', counterText: '')),
                ),
                const SizedBox(width: 8),
                SizedBox(height: 52, child: OutlinedButton(onPressed: c.busy == 'verify' ? null : () => c.verify(phone.text, code.text), child: const Text('확인'))),
              ]),
              const Padding(padding: EdgeInsets.only(top: 4, left: 4), child: Text('테스트 인증번호는 000000 입니다.', style: TextStyle(fontSize: 13, color: AppColors.muted))),
              _hint(fe['code']),
            ],
            if (c.verified) _hint('✓ 연락처 인증을 마쳤어요.', ok: true),
            const SizedBox(height: 16),
            TextField(
              controller: username,
              autocorrect: false,
              decoration: const InputDecoration(labelText: '아이디', hintText: '영문 소문자로 시작, 4~20자'),
              onChanged: (v) {
                final lower = v.toLowerCase();
                if (lower != v) username.value = TextEditingValue(text: lower, selection: TextSelection.collapsed(offset: lower.length));
                c.usernameChanged(lower);
              },
            ),
            if (username.text.isNotEmpty && !isValidUsername(username.text)) _hint('영문 소문자로 시작하는 4~20자(영문 소문자, 숫자)로 입력해 주세요.'),
            if (c.usernameAvailable == true) _hint('사용할 수 있는 아이디예요.', ok: true),
            if (c.usernameAvailable == false) _hint('이미 있는 아이디예요.'),
            _hint(fe['username']),
            const SizedBox(height: 16),
            TextField(controller: pw, obscureText: true, decoration: const InputDecoration(labelText: '비밀번호', hintText: '영문+숫자 8~64자'), onChanged: (_) => setState(() {})),
            if (pw.text.isNotEmpty && !isValidPassword(pw.text)) _hint('영문과 숫자를 모두 넣어 8~64자로 입력해 주세요.'),
            _hint(fe['password']),
            const SizedBox(height: 16),
            TextField(controller: pw2, obscureText: true, decoration: const InputDecoration(labelText: '비밀번호 확인'), onChanged: (_) => setState(() {})),
            if (pw2.text.isNotEmpty && pw.text != pw2.text) _hint('비밀번호가 같지 않아요.'),
            if (c.error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(c.error!, style: const TextStyle(color: AppColors.error))),
            const SizedBox(height: 20),
            FilledButton(onPressed: _valid && c.busy != 'signup' ? _submit : null, child: Text(c.busy == 'signup' ? '가입 중…' : '가입하기')),
          ]);
        },
      ),
    );
  }
}
