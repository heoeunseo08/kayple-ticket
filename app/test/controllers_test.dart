// Controller 는 화면(BuildContext) 없이 상태와 규칙만 가지고 있어서, 네트워크 없이 바로 검사할 수 있다.
import 'package:flutter_test/flutter_test.dart';
import 'package:ticket_app/controllers/detail_controller.dart';
import 'package:ticket_app/controllers/profile_controller.dart';
import 'package:ticket_app/controllers/signup_controller.dart';
import 'package:ticket_app/models/reservation.dart';
import 'package:ticket_app/models/ticket.dart';

TicketDetail _ticket({String status = 'ON_SALE', int max = 4, List<Map<String, dynamic>>? shows}) => TicketDetail.fromJson({
      'id': 'tk_1',
      'title': '테스트 공연',
      'status': status,
      'minPrice': 10000,
      'maxPerOrder': max,
      'shows': shows ??
          [
            {'id': 's1', 'startsAt': '2026-12-05T09:00:00Z', 'price': 10000, 'remaining': 100},
            {'id': 's2', 'startsAt': '2026-12-06T09:00:00Z', 'price': 20000, 'remaining': 2},
            {'id': 's3', 'startsAt': '2026-12-07T09:00:00Z', 'price': 30000, 'remaining': 0},
          ],
    });

void main() {
  group('DetailController 회차·매수·총액', () {
    test('회차를 고르기 전에는 예약할 수 없고 총액이 없다', () {
      final c = DetailController('tk_1')..ticket = _ticket();
      expect(c.canBuy, isFalse);
      expect(c.total, isNull);
      expect(c.buttonLabel, '회차를 골라 주세요');
    });

    test('회차를 고르면 총액 = 회차 가격 × 매수', () {
      final c = DetailController('tk_1')..ticket = _ticket();
      c.selectShow('s1');
      c.increase();
      c.increase();
      expect(c.qty, 3);
      expect(c.total, 30000);
      expect(c.buttonLabel, '예약하기');
    });

    test('매수 상한은 1회 최대 매수와 남은 좌석 중 작은 값', () {
      final c = DetailController('tk_1')..ticket = _ticket();
      c.selectShow('s1');
      for (var i = 0; i < 10; i++) {
        c.increase();
      }
      expect(c.qty, 4, reason: 'maxPerOrder 4');
      c.selectShow('s2');
      expect(c.maxQty, 2, reason: '남은 좌석 2');
      expect(c.qty, 2, reason: '회차를 바꾸면 상한에 맞춰 줄어든다');
    });

    test('매수는 1 아래로 내려가지 않는다', () {
      final c = DetailController('tk_1')..ticket = _ticket();
      c.selectShow('s1');
      c.decrease();
      expect(c.qty, 1);
    });

    test('매진·오픈 예정 티켓은 예약 버튼 문구가 바뀌고 살 수 없다', () {
      final sold = DetailController('tk_1')..ticket = _ticket(status: 'SOLD_OUT');
      sold.selectShow('s1');
      expect(sold.canBuy, isFalse);
      expect(sold.buttonLabel, '매진');
      final soon = DetailController('tk_1')..ticket = _ticket(status: 'COMING_SOON');
      expect(soon.buttonLabel, '오픈 예정');
    });

    test('비로그인으로 예약하면 서버에 보내지 않고 NeedsLogin', () async {
      final c = DetailController('tk_1')..ticket = _ticket();
      c.selectShow('s1');
      expect(await c.reserve(), isA<NeedsLogin>());
      expect(c.submitting, isFalse);
    });
  });

  group('ProfileController 예약 요약', () {
    Reservation r(String status, String startsAt, int total) =>
        Reservation.fromJson({'id': 'r', 'status': status, 'quantity': 1, 'totalPrice': total, 'show': {'startsAt': startsAt}});

    test('확정 건수·다가오는 공연·총 결제는 확정 예약만 센다', () {
      final c = ProfileController()
        ..reservations = [
          r('CONFIRMED', '2026-12-10T09:00:00Z', 10000),
          r('CONFIRMED', '2026-12-01T09:00:00Z', 20000), // 지난 공연
          r('CANCELLED', '2026-12-11T09:00:00Z', 30000),
          r('CONFIRMED', '2026-12-08T09:00:00Z', 40000),
        ];
      final now = DateTime.utc(2026, 12, 4);
      expect(c.confirmed.length, 3);
      expect(c.totalPaid, 70000);
      final up = c.upcoming(now);
      expect(up.length, 2);
      expect(up.first.showStartsAt, '2026-12-08T09:00:00Z', reason: '가까운 공연이 먼저');
    });
  });

  group('SignupController 가입 버튼 조건', () {
    test('연락처 인증 전에는 다른 입력이 다 맞아도 가입할 수 없다', () {
      final c = SignupController();
      expect(c.canSubmit(name: '홍길동', username: 'gildong', password: 'ticket2026', password2: 'ticket2026'), isFalse);
      c.dispose();
    });

    test('인증을 마치면 규칙에 맞는 입력으로 가입할 수 있다', () {
      final c = SignupController()..verificationToken = 'vtk_test';
      expect(c.canSubmit(name: '홍길동', username: 'gildong', password: 'ticket2026', password2: 'ticket2026'), isTrue);
      expect(c.canSubmit(name: '홍길동', username: 'gildong', password: 'ticket2026', password2: 'different1'), isFalse);
      c.dispose();
    });

    test('연락처를 고치면 인증을 처음부터 다시 해야 한다', () {
      final c = SignupController()
        ..verificationToken = 'vtk_test'
        ..codeSent = true;
      c.phoneChanged();
      expect(c.verified, isFalse);
      expect(c.codeSent, isFalse);
      c.dispose();
    });
  });
}
