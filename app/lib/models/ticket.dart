/// Model: 티켓·회차 (GET /v1/tickets, /v1/tickets/popular, /v1/tickets/{id})
class Ticket {
  final String id, title, category, categoryName, venue, status;
  final String? posterUrl, nextShowAt;
  final int minPrice, remaining;
  final int? rank;
  bool get onSale => status == 'ON_SALE';
  Ticket.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        title = j['title'] ?? '',
        category = j['category'] ?? '',
        categoryName = j['categoryName'] ?? '',
        venue = j['venue'] ?? '',
        status = j['status'] ?? 'ON_SALE',
        posterUrl = j['posterUrl'],
        nextShowAt = j['nextShowAt'],
        minPrice = j['minPrice'] ?? 0,
        remaining = j['remaining'] ?? 0,
        rank = j['rank'];
}

class Show {
  final String id, startsAt;
  final int price, remaining;
  Show.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        startsAt = j['startsAt'],
        price = j['price'] ?? 0,
        remaining = j['remaining'] ?? 0;
}

class TicketDetail extends Ticket {
  final String description, notice;
  final int maxPerOrder;
  final String? saleOpensAt;
  final List<Show> shows;
  TicketDetail.fromJson(super.j)
      : description = j['description'] ?? '',
        notice = j['notice'] ?? '',
        maxPerOrder = j['maxPerOrder'] ?? 4,
        saleOpensAt = j['saleOpensAt'],
        shows = ((j['shows'] as List?) ?? []).map((e) => Show.fromJson(e)).toList(),
        super.fromJson();
}
