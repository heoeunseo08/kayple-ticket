// 표시 도우미 단위 테스트: 금액(won), 한국 시각(kst), 상태 이름(statusLabel)
import 'package:flutter_test/flutter_test.dart';
import 'package:ticket_app/utils/format.dart';

void main() {
  group('won() 금액 표시', () {
    test('0원은 "무료"로 보여 준다', () {
      expect(won(0), '무료');
    });
    test('세 자리마다 쉼표를 넣고 "원"을 붙인다', () {
      expect(won(1000), '1,000원');
      expect(won(99000), '99,000원');
      expect(won(220000), '220,000원');
      expect(won(1234567), '1,234,567원');
    });
    test('세 자리 이하는 쉼표 없이 보여 준다', () {
      expect(won(500), '500원');
    });
  });

  group('kst() UTC → 한국 시각', () {
    test('UTC에 9시간을 더해 월·일·요일·시각으로 보여 준다', () {
      // API 문서 예시: 2026-12-04T10:30:00Z → 한국 시각 12월 4일(금) 19:30
      expect(kst('2026-12-04T10:30:00Z'), '12월 4일 (금) 19:30');
    });
    test('한국 시각으로 날짜가 바뀌면 다음 날·다음 요일이 된다', () {
      expect(kst('2026-12-04T15:30:00Z'), '12월 5일 (토) 00:30');
      expect(kst('2026-12-04T14:59:00Z'), '12월 4일 (금) 23:59');
    });
    test('year: true 이면 연도를 붙인다', () {
      expect(kst('2026-12-05T09:00:00Z', year: true), '2026년 12월 5일 (토) 18:00');
    });
    test('연말 UTC 시각이 한국에서는 다음 해가 된다', () {
      expect(kst('2026-12-31T15:00:00Z', year: true), '2027년 1월 1일 (금) 00:00');
      expect(kst('2026-12-31T14:00:00Z', year: true), '2026년 12월 31일 (목) 23:00');
    });
    test('시·분은 두 자리로 채운다', () {
      expect(kst('2026-12-06T00:05:00Z'), '12월 6일 (일) 09:05');
    });
    test('오프셋이 붙은 시각도 한국 시각으로 바꾼다', () {
      expect(kst('2026-12-04T19:30:00+09:00'), '12월 4일 (금) 19:30');
    });
    test('모든 요일 이름이 맞다 (월~일)', () {
      // 2026-12-07(월) ~ 2026-12-13(일), 한국 정오 = UTC 03:00
      const names = ['월', '화', '수', '목', '금', '토', '일'];
      for (var i = 0; i < 7; i++) {
        final day = 7 + i;
        expect(kst('2026-12-${day.toString().padLeft(2, '0')}T03:00:00Z'), '12월 $day일 (${names[i]}) 12:00');
      }
    });
  });

  group('maskPhone() 연락처 가리기', () {
    test('11자리는 가운데 4자리를 가린다', () => expect(maskPhone('01012345678'), '010-****-5678'));
    test('11자리가 아니면 그대로 둔다', () => expect(maskPhone('0101234'), '0101234'));
  });

  group('kstDate() 가입일', () {
    test('UTC 01:02 → 같은 날', () => expect(kstDate('2026-12-01T01:02:03Z'), '2026.12.01'));
    test('UTC 15:00 은 한국 다음 날', () => expect(kstDate('2026-12-31T15:00:00Z'), '2027.01.01'));
  });

  group('statusLabel 티켓 상태 이름', () {
    test('API 상태 코드를 한국어로 바꾼다', () {
      expect(statusLabel['ON_SALE'], '판매 중');
      expect(statusLabel['SOLD_OUT'], '매진');
      expect(statusLabel['COMING_SOON'], '오픈 예정');
    });
  });
}
