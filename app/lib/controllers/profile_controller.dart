import '../models/reservation.dart';
import '../models/user.dart';
import '../services/api_client.dart';
import '../services/session.dart';
import 'base_controller.dart';

/// 내 프로필: 회원 정보(/v1/me) + 예약 요약 + 로그아웃
class ProfileController extends BaseController {
  UserInfo? me = Session.instance.user; // 저장된 정보로 먼저 그리고 최신화
  List<Reservation>? reservations;
  String? error;

  bool get canRetry => Session.instance.loggedIn;
  List<Reservation> get confirmed => reservations?.where((r) => r.confirmed).toList() ?? [];

  /// 다가오는 공연 (가까운 순)
  List<Reservation> upcoming([DateTime? now]) {
    final n = (now ?? DateTime.now()).toUtc();
    return confirmed.where((r) => r.isUpcoming(n)).toList()..sort((a, b) => a.showStartsAt.compareTo(b.showStartsAt));
  }

  int get totalPaid => confirmed.fold(0, (s, r) => s + r.totalPrice);

  Future<void> load() async {
    error = null;
    update();
    try {
      final r = await Future.wait([Api.me(), Api.myReservations()]);
      me = r[0] as UserInfo;
      reservations = r[1] as List<Reservation>;
    } on ApiError catch (e) {
      error = e.message;
    }
    update();
  }

  Future<void> logout() => Api.logout();
}
