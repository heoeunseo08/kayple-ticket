// 모델 fromJson·ApiError 단위 테스트 (API 문서의 응답 예시 기준)
import 'package:flutter_test/flutter_test.dart';
import 'package:ticket_app/models/reservation.dart';
import 'package:ticket_app/models/ticket.dart';
import 'package:ticket_app/models/user.dart';
import 'package:ticket_app/services/api_client.dart';
import 'package:ticket_app/utils/format.dart';

void main() {
  group('Ticket.fromJson', () {
    test('목록 항목을 읽는다', () {
      final t = Ticket.fromJson({
        'id': 'tk_1001',
        'title': '밤하늘 라이브: 겨울 콘서트',
        'category': 'CONCERT',
        'categoryName': '콘서트',
        'venue': '한강아트센터 대극장',
        'posterUrl': 'https://recruit.kayple.com/assets/tickets/tk_1001.jpg',
        'minPrice': 99000,
        'status': 'ON_SALE',
        'remaining': 480,
        'nextShowAt': '2026-12-04T10:30:00Z',
      });
      expect(t.id, 'tk_1001');
      expect(t.categoryName, '콘서트');
      expect(t.minPrice, 99000);
      expect(t.remaining, 480);
      expect(t.posterUrl, isNotNull);
      expect(t.rank, isNull);
    });

    test('포스터가 없는 티켓(posterUrl: null)도 읽는다', () {
      final t = Ticket.fromJson({'id': 'tk_1008', 'title': '어쿠스틱 나이트', 'posterUrl': null, 'status': 'ON_SALE'});
      expect(t.posterUrl, isNull);
    });

    test('빠진 값은 기본값으로 채운다', () {
      final t = Ticket.fromJson({'id': 'tk_x'});
      expect(t.title, '');
      expect(t.status, 'ON_SALE');
      expect(t.minPrice, 0);
      expect(t.remaining, 0);
      expect(t.nextShowAt, isNull);
    });

    test('인기 티켓의 rank 를 읽는다', () {
      final t = Ticket.fromJson({'rank': 1, 'id': 'tk_1001', 'title': '밤하늘 라이브', 'status': 'ON_SALE', 'minPrice': 99000});
      expect(t.rank, 1);
    });
  });

  group('TicketDetail.fromJson', () {
    test('회차 목록, 최대 매수, 오픈 시각을 읽는다', () {
      final d = TicketDetail.fromJson({
        'id': 'tk_1011',
        'title': '인디 밴드 페스타',
        'status': 'COMING_SOON',
        'description': '첫 줄\n둘째 줄',
        'notice': '유의사항',
        'maxPerOrder': 4,
        'saleOpensAt': '2026-12-07T05:00:00Z',
        'shows': [
          {'id': 's1', 'startsAt': '2026-12-20T10:00:00Z', 'price': 49000, 'remaining': 248},
          {'id': 's2', 'startsAt': '2026-12-21T10:00:00Z', 'price': 49000, 'remaining': 0},
        ],
      });
      expect(d.status, 'COMING_SOON');
      expect(d.description, contains('\n'));
      expect(d.saleOpensAt, '2026-12-07T05:00:00Z');
      expect(d.shows, hasLength(2));
      expect(d.shows[0].price, 49000);
      expect(d.shows[1].remaining, 0);
    });

    test('shows·maxPerOrder 가 없으면 빈 목록과 4매', () {
      final d = TicketDetail.fromJson({'id': 'tk_x', 'title': 't'});
      expect(d.shows, isEmpty);
      expect(d.maxPerOrder, 4);
      expect(d.saleOpensAt, isNull);
      expect(d.description, '');
    });

    test('무료 티켓은 가격 0', () {
      final d = TicketDetail.fromJson({
        'id': 'tk_1013',
        'title': '여행자의 서재: 북아트 전',
        'minPrice': 0,
        'shows': [{'id': 's', 'startsAt': '2026-12-05T03:00:00Z', 'price': 0, 'remaining': 106}],
      });
      expect(d.minPrice, 0);
      expect(won(d.shows.first.price * 2), '무료');
    });
  });

  group('Reservation.fromJson', () {
    test('예약 응답의 ticket·show 를 펼쳐 읽는다', () {
      final r = Reservation.fromJson({
        'id': 'rsv_0mx3gur35d525wxw6',
        'status': 'CONFIRMED',
        'quantity': 2,
        'unitPrice': 110000,
        'totalPrice': 220000,
        'createdAt': '2026-12-01T01:12:14Z',
        'cancelledAt': null,
        'ticket': {'id': 'tk_1001', 'title': '밤하늘 라이브: 겨울 콘서트', 'venue': '한강아트센터 대극장', 'posterUrl': null},
        'show': {'id': 'tk_1001-20261205-1800', 'startsAt': '2026-12-05T09:00:00Z'},
      });
      expect(r.id, 'rsv_0mx3gur35d525wxw6');
      expect(r.ticketTitle, '밤하늘 라이브: 겨울 콘서트');
      expect(r.venue, '한강아트센터 대극장');
      expect(r.posterUrl, isNull);
      expect(r.showStartsAt, '2026-12-05T09:00:00Z');
      expect(r.quantity, 2);
      expect(r.totalPrice, 220000);
    });

    test('내 예약 목록의 짧은 항목(ticket·show 없음)도 읽는다', () {
      final r = Reservation.fromJson({'id': 'rsv_1', 'status': 'CANCELLED', 'quantity': 2, 'totalPrice': 220000});
      expect(r.status, 'CANCELLED');
      expect(r.ticketTitle, '');
      expect(r.showStartsAt, '');
    });
  });

  group('UserInfo', () {
    test('fromJson → toJson 이 같은 값을 돌려준다', () {
      final j = {'id': 'usr_1', 'username': 'gildong', 'name': '홍길동', 'phone': '01012345678', 'createdAt': '2026-12-01T01:02:03Z'};
      expect(UserInfo.fromJson(j).toJson(), j);
    });
    test('createdAt 이 없던 예전 저장 데이터도 읽는다 (빈 문자열)', () {
      final u = UserInfo.fromJson({'id': 'usr_1', 'username': 'gildong', 'name': '홍길동', 'phone': '01012345678'});
      expect(u.createdAt, '');
    });
  });

  group('ApiError', () {
    test('fields 를 문자열 맵으로 돌려준다', () {
      final e = ApiError(400, 'VALIDATION_ERROR', '입력값을 확인해 주세요.', {
        'fields': {'phone': '휴대폰 번호를 숫자만 11자리로 보내 주세요 (예: 01012345678).'},
      });
      expect(e.fields['phone'], startsWith('휴대폰 번호'));
      expect(e.toString(), '입력값을 확인해 주세요.');
    });
    test('fields 가 없으면 빈 맵', () {
      expect(ApiError(409, 'SOLD_OUT', '매진').fields, isEmpty);
    });
  });
}
