import '../models/reservation.dart';
import '../services/api_client.dart';
import '../services/session.dart';
import 'base_controller.dart';

/// 내 예약 목록 (최신순 50건)
class MyReservationsController extends BaseController {
  List<Reservation>? items;
  String? error;

  bool get canRetry => Session.instance.loggedIn;

  Future<void> load() async {
    error = null;
    update();
    try {
      items = await Api.myReservations();
    } on ApiError catch (e) {
      error = e.message;
    }
    update();
  }
}
