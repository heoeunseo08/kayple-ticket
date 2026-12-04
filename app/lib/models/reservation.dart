/// Model: 예약 (POST /v1/reservations, GET /v1/me/reservations)
class Reservation {
  final String id, status, createdAt, ticketTitle, venue, showStartsAt;
  final String? posterUrl;
  final int quantity, totalPrice;
  Reservation.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        status = j['status'] ?? 'CONFIRMED',
        createdAt = j['createdAt'] ?? '',
        ticketTitle = j['ticket']?['title'] ?? '',
        venue = j['ticket']?['venue'] ?? '',
        posterUrl = j['ticket']?['posterUrl'],
        showStartsAt = j['show']?['startsAt'] ?? '',
        quantity = j['quantity'] ?? 0,
        totalPrice = j['totalPrice'] ?? 0;

  bool get confirmed => status == 'CONFIRMED';

  /// 아직 시작하지 않은 확정 예약인지
  bool isUpcoming(DateTime nowUtc) =>
      confirmed && showStartsAt.isNotEmpty && DateTime.parse(showStartsAt).isAfter(nowUtc);
}
