// 로그인 상태 저장(SharedPreferences 목) 과 네트워크 없이 끝나는 Api 동작
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ticket_app/models/user.dart';
import 'package:ticket_app/services/api_client.dart';
import 'package:ticket_app/services/session.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final s = Session.instance;
  final user = UserInfo.fromJson({'id': 'usr_1', 'username': 'gildong', 'name': '홍길동', 'phone': '01012345678'});

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await s.clear();
  });

  test('처음에는 로그인하지 않은 상태', () {
    expect(s.loggedIn, isFalse);
  });

  test('set() 하면 로그인 상태가 되고 저장소에 남는다 (앱 재시작 후 로그인 유지)', () async {
    await s.set('atk_a', 'rtk_a', user);
    expect(s.loggedIn, isTrue);

    // 앱을 다시 켠 것처럼 메모리를 비우고 저장소에서 다시 읽는다
    s.accessToken = s.refreshToken = null;
    s.user = null;
    expect(s.loggedIn, isFalse);
    await s.load();
    expect(s.loggedIn, isTrue);
    expect(s.accessToken, 'atk_a');
    expect(s.refreshToken, 'rtk_a');
    expect(s.user?.name, '홍길동');
  });

  test('토큰만 새로 받으면(user: null) 사용자 정보는 그대로', () async {
    await s.set('atk_a', 'rtk_a', user);
    await s.set('atk_b', 'rtk_b', null);
    expect(s.accessToken, 'atk_b');
    expect(s.user?.username, 'gildong');
  });

  test('clear() 하면 로그아웃되고 저장소에서도 지워진다', () async {
    await s.set('atk_a', 'rtk_a', user);
    await s.clear();
    expect(s.loggedIn, isFalse);
    final p = await SharedPreferences.getInstance();
    expect(p.getString('kayple.auth'), isNull);
  });

  test('저장값이 깨져 있어도 앱이 죽지 않는다', () async {
    SharedPreferences.setMockInitialValues({'kayple.auth': '{깨진 JSON'});
    await s.load();
    expect(s.loggedIn, isFalse);
  });

  test('변경되면 listener 에 알린다', () async {
    var n = 0;
    void l() => n++;
    s.addListener(l);
    await s.set('atk', 'rtk', user);
    await s.clear();
    s.removeListener(l);
    expect(n, 2);
  });

  group('로그인하지 않으면 서버에 보내지 않고 UNAUTHORIZED', () {
    test('예약하기', () async {
      await expectLater(
        Api.reserve('tk_1001', 'tk_1001-20261205-1800', 1, 'key'),
        throwsA(isA<ApiError>()
            .having((e) => e.code, 'code', 'UNAUTHORIZED')
            .having((e) => e.message, 'message', '로그인이 필요해요.')),
      );
    });
    test('내 예약', () async {
      await expectLater(Api.myReservations(), throwsA(isA<ApiError>().having((e) => e.status, 'status', 401)));
    });
  });

  test('로그아웃은 저장된 로그인 정보를 바로 지운다', () async {
    // refreshToken 이 없으면 서버 호출 없이 끝난다
    s.accessToken = 'atk';
    s.user = user;
    await Api.logout();
    expect(s.loggedIn, isFalse);
  });
}
