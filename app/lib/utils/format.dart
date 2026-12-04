import 'package:intl/intl.dart';

final _won = NumberFormat('#,###', 'ko_KR');
String won(int n) => n == 0 ? '무료' : '${_won.format(n)}원';

/// UTC → 한국 시각(UTC+9, 서머타임 없음)
String kst(String iso, {bool year = false}) {
  final d = DateTime.parse(iso).toUtc().add(const Duration(hours: 9));
  const wd = ['월', '화', '수', '목', '금', '토', '일'];
  final hm = '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  return '${year ? '${d.year}년 ' : ''}${d.month}월 ${d.day}일 (${wd[d.weekday - 1]}) $hm';
}

const statusLabel = {'ON_SALE': '판매 중', 'SOLD_OUT': '매진', 'COMING_SOON': '오픈 예정'};

/// 01012345678 → 010-****-5678
String maskPhone(String p) => p.length == 11 ? '${p.substring(0, 3)}-****-${p.substring(7)}' : p;

/// UTC → 한국 날짜 2026.12.01
String kstDate(String iso) {
  final d = DateTime.parse(iso).toUtc().add(const Duration(hours: 9));
  return '${d.year}.${d.month.toString().padLeft(2, '0')}.${d.day.toString().padLeft(2, '0')}';
}
