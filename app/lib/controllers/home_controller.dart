import '../models/ticket.dart';
import '../services/api_client.dart';
import 'base_controller.dart';

/// 메인: 인기 티켓 + 전체 티켓(카테고리, 커서 페이지 넘김)
class HomeController extends BaseController {
  static const categories = [('', '전체'), ('CONCERT', '콘서트'), ('MUSICAL', '뮤지컬'), ('EXHIBITION', '전시'), ('SPORTS', '스포츠')];

  List<Ticket>? popular;
  String? popularError;

  String category = '';
  final List<Ticket> items = [];
  String? cursor;
  int? total;
  bool loadingList = false;
  String? listError;
  int _gen = 0; // 카테고리를 바꿨을 때 늦게 온 이전 응답 무시

  bool get hasMore => cursor != null;
  bool get isEmpty => !loadingList && listError == null && items.isEmpty && total == 0;

  Future<void> start() => Future.wait([loadPopular(), loadList(reset: true)]);

  Future<void> loadPopular() async {
    popularError = null;
    update();
    try {
      popular = await Api.popular();
    } on ApiError catch (e) {
      popularError = e.message;
    }
    update();
  }

  Future<void> loadList({bool reset = false}) async {
    final gen = reset ? ++_gen : _gen;
    loadingList = true;
    listError = null;
    if (reset) {
      items.clear();
      cursor = null;
      total = null;
    }
    update();
    try {
      final (list, next, t) = await Api.tickets(cursor: reset ? null : cursor, category: category);
      if (gen != _gen) return;
      final seen = items.map((e) => e.id).toSet();
      items.addAll(list.where((e) => !seen.contains(e.id)));
      cursor = next;
      total = t;
    } on ApiError catch (e) {
      if (gen == _gen) listError = e.message;
    } finally {
      if (gen == _gen) {
        loadingList = false;
        update();
      }
    }
  }

  /// 스크롤이 끝 근처에 오면 다음 쪽
  void loadMoreIfNeeded() {
    if (!loadingList && listError == null && hasMore) loadList();
  }

  void retryList() => loadList(reset: items.isEmpty);

  void selectCategory(String value) {
    if (category == value) return;
    category = value;
    loadList(reset: true);
  }
}
