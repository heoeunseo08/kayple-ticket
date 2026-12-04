import 'package:flutter/material.dart';
import '../theme.dart';
import '../api.dart';
import 'signup.dart';

/// 성공하면 Navigator.pop(true) → 이 화면을 연 곳(티켓 상세 등)으로 돌아간다
class LoginScreen extends StatefulWidget {
  final bool reason;
  const LoginScreen({super.key, this.reason = false});
  @override
  State<LoginScreen> createState() => _LoginState();
}

class _LoginState extends State<LoginScreen> {
  final _u = TextEditingController(), _p = TextEditingController();
  String? err;
  bool busy = false;

  Future<void> _submit() async {
    if (_u.text.trim().isEmpty || _p.text.isEmpty) { setState(() => err = '아이디와 비밀번호를 입력해 주세요.'); return; }
    setState(() { busy = true; err = null; });
    try {
      await Api.login(_u.text.trim(), _p.text);
      if (mounted) Navigator.pop(context, true);
    } on ApiError catch (e) {
      if (mounted) {
        setState(() => err = e.code == 'TOO_MANY_ATTEMPTS' && e.data['retryAfter'] != null
            ? '${e.message} (${e.data['retryAfter']}초 뒤 다시 시도)' : e.message);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _signup() async {
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const SignupScreen()));
    if (ok == true && mounted) Navigator.pop(context, true); // 가입 = 로그인 → 보던 화면으로
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('로그인')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          if (widget.reason) const Padding(padding: EdgeInsets.only(bottom: 16),
              child: Text('예약하려면 로그인해 주세요. 로그인하면 보던 화면으로 돌아가요.', style: TextStyle(color: AppColors.muted))),
          TextField(controller: _u, decoration: const InputDecoration(labelText: '아이디'), autocorrect: false, textInputAction: TextInputAction.next),
          const SizedBox(height: 12),
          TextField(controller: _p, decoration: const InputDecoration(labelText: '비밀번호'), obscureText: true, onSubmitted: (_) => _submit()),
          if (err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err!, style: const TextStyle(color: AppColors.error))),
          const SizedBox(height: 16),
          FilledButton(onPressed: busy ? null : _submit, child: Text(busy ? '로그인 중…' : '로그인')),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Text('아직 회원이 아니신가요?'),
            TextButton(onPressed: _signup, child: const Text('회원가입')),
          ]),
        ]),
      );
}
