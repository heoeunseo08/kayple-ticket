import 'package:uuid/uuid.dart';
import '../models/reservation.dart';
import '../models/ticket.dart';
import '../services/api_client.dart';
import '../services/session.dart';
import 'base_controller.dart';

/// 예약하기를 누른 결과. 화면 이동은 View 가 이 값을 보고 정한다.
sealed class ReserveOutcome {}

class NeedsLogin extends ReserveOutcome {}

class Reserved extends ReserveOutcome {
  final Reservation reservation;
  Reserved(this.reservation);
}

class ReserveFailed extends ReserveOutcome {}

/// 상세: 회차·매수 선택, 총 결제 금액, 예약
///
/// 선택 상태가 이 Controller 에 있고, 로그인 화면은 상세 위에 push 했다가 pop 하므로
/// 로그인·회원가입 뒤 돌아와도 고른 회차와 매수가 그대로 남는다.
class DetailController extends BaseController {
  final String ticketId;
  DetailController(this.ticketId);

  TicketDetail? ticket;
  String? error;
  String? showId;
  int _qty = 1;
  bool submitting = false;
  String? reserveError;
  String? _idemSig, _idemKey; // 같은 선택으로 다시 보내면 같은 키 → 중복 예약 방지

  Show? get show => ticket?.shows.where((s) => s.id == showId).firstOrNull;

  int get maxQty {
    final s = show;
    final m = ticket?.maxPerOrder ?? 4;
    return s == null ? m : (s.remaining < m ? s.remaining : m).clamp(1, m);
  }

  int get qty => _qty > maxQty ? maxQty : _qty;
  bool get canBuy => ticket?.onSale == true && show != null && show!.remaining > 0;
  int? get total => show == null ? null : show!.price * qty;

  String get buttonLabel {
    final t = ticket;
    if (submitting) return '예약 중…';
    if (t?.status == 'SOLD_OUT') return '매진';
    if (t?.status == 'COMING_SOON') return '오픈 예정';
    if (show == null) return '회차를 골라 주세요';
    return '예약하기';
  }

  Future<void> load() async {
    error = null;
    update();
    try {
      ticket = await Api.ticket(ticketId);
    } on ApiError catch (e) {
      error = e.code == 'TICKET_NOT_FOUND' ? '없는 티켓이에요.' : e.message;
    }
    update();
  }

  void selectShow(String id) {
    showId = id;
    reserveError = null;
    update();
  }

  void increase() {
    if (canBuy && qty < maxQty) _qty = qty + 1;
    reserveError = null;
    update();
  }

  void decrease() {
    if (canBuy && qty > 1) _qty = qty - 1;
    reserveError = null;
    update();
  }

  /// 로그인이 필요하면 [NeedsLogin], 성공하면 [Reserved], 실패하면 [ReserveFailed] (사유는 [reserveError])
  Future<ReserveOutcome> reserve() async {
    final s = show, t = ticket;
    if (s == null || t == null) return ReserveFailed();
    if (!Session.instance.loggedIn) return NeedsLogin();

    final sig = '${s.id}:$qty';
    if (_idemSig != sig) {
      _idemSig = sig;
      _idemKey = const Uuid().v4();
    }
    submitting = true;
    reserveError = null;
    update();
    try {
      final r = await Api.reserve(t.id, s.id, qty, _idemKey!);
      _idemSig = null;
      return Reserved(r);
    } on ApiError catch (e) {
      if (const ['SOLD_OUT', 'NOT_ENOUGH_SEATS', 'SHOW_NOT_FOUND', 'NOT_ON_SALE_YET'].contains(e.code)) {
        _idemSig = null;
        load(); // 남은 좌석 최신화
      }
      reserveError = e.code == 'NOT_ENOUGH_SEATS' && e.data['remaining'] is int
          ? '남은 좌석이 ${e.data['remaining']}석이에요. 매수를 줄여 주세요.'
          : e.message;
      return ReserveFailed();
    } finally {
      submitting = false;
      update();
    }
  }

  /// 로그인·프로필 화면에서 돌아왔을 때 (로그인 상태가 바뀌었을 수 있음)
  void refreshSession() => update();
}
