import '../services/api_client.dart';
import 'base_controller.dart';

/// 로그인: 성공하면 true. View 는 true 를 받으면 pop(true) 로 보던 화면에 돌아간다.
class LoginController extends BaseController {
  String? error;
  bool busy = false;

  Future<bool> submit(String username, String password) async {
    if (username.trim().isEmpty || password.isEmpty) {
      error = '아이디와 비밀번호를 입력해 주세요.';
      update();
      return false;
    }
    busy = true;
    error = null;
    update();
    try {
      await Api.login(username.trim(), password);
      return true;
    } on ApiError catch (e) {
      error = e.code == 'TOO_MANY_ATTEMPTS' && e.data['retryAfter'] != null
          ? '${e.message} (${e.data['retryAfter']}초 뒤 다시 시도)'
          : e.message;
      return false;
    } finally {
      busy = false;
      update();
    }
  }
}
