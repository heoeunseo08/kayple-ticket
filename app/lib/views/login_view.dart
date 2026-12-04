import 'package:flutter/material.dart';
import '../controllers/login_controller.dart';
import '../theme.dart';
import 'signup_view.dart';

/// View: 로그인. 성공하면 Navigator.pop(true) → 이 화면을 연 곳(티켓 상세 등)으로 돌아간다
class LoginScreen extends StatefulWidget {
  final bool reason;
  const LoginScreen({super.key, this.reason = false});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final c = LoginController();
  final _u = TextEditingController(), _p = TextEditingController();

  @override
  void dispose() {
    c.dispose();
    _u.dispose();
    _p.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ok = await c.submit(_u.text, _p.text);
    if (ok && mounted) Navigator.pop(context, true);
  }

  Future<void> _signup() async {
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const SignupScreen()));
    if (ok == true && mounted) Navigator.pop(context, true); // 가입 = 로그인 → 보던 화면으로
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('로그인')),
        body: ListenableBuilder(
          listenable: c,
          builder: (context, _) => ListView(padding: const EdgeInsets.all(16), children: [
            if (widget.reason)
              const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: Text('예약하려면 로그인해 주세요. 로그인하면 보던 화면으로 돌아가요.', style: TextStyle(color: AppColors.muted)),
              ),
            TextField(controller: _u, decoration: const InputDecoration(labelText: '아이디'), autocorrect: false, textInputAction: TextInputAction.next),
            const SizedBox(height: 12),
            TextField(controller: _p, decoration: const InputDecoration(labelText: '비밀번호'), obscureText: true, onSubmitted: (_) => _submit()),
            if (c.error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(c.error!, style: const TextStyle(color: AppColors.error))),
            const SizedBox(height: 16),
            FilledButton(onPressed: c.busy ? null : _submit, child: Text(c.busy ? '로그인 중…' : '로그인')),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Text('아직 회원이 아니신가요?'),
              TextButton(onPressed: _signup, child: const Text('회원가입')),
            ]),
          ]),
        ),
      );
}
