// API client: 타임아웃, 일시 오류 재시도(GET·Idempotency-Key POST), 토큰 자동 갱신, 한국어 오류 메시지
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

const baseUrl = 'https://ticket.recruit.kayple.com';

class ApiError implements Exception {
  final int status;
  final String code;
  final String message;
  final Map<String, dynamic> data;
  ApiError(this.status, this.code, this.message, [this.data = const {}]);
  Map<String, String> get fields =>
      (data['fields'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ?? {};
  @override
  String toString() => message;
}

class Ticket {
  final String id, title, category, categoryName, venue, status;
  final String? posterUrl, nextShowAt;
  final int minPrice, remaining;
  final int? rank;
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
}

class UserInfo {
  final String id, username, name, phone, createdAt;
  UserInfo.fromJson(Map<String, dynamic> j)
      : id = j['id'] ?? '',
        username = j['username'] ?? '',
        name = j['name'] ?? '',
        phone = j['phone'] ?? '',
        createdAt = j['createdAt'] ?? '';
  Map<String, dynamic> toJson() => {'id': id, 'username': username, 'name': name, 'phone': phone, 'createdAt': createdAt};
}

/// 로그인 상태. 화면은 이 객체를 listen 한다.
class Session extends ChangeNotifier {
  static final Session instance = Session._();
  Session._();
  static const _key = 'kayple.auth';
  String? accessToken, refreshToken;
  UserInfo? user;
  bool get loggedIn => accessToken != null && user != null;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final s = p.getString(_key);
    if (s == null) return;
    try {
      final j = jsonDecode(s);
      accessToken = j['accessToken'];
      refreshToken = j['refreshToken'];
      user = UserInfo.fromJson(j['user']);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> set(String at, String rt, UserInfo? u) async {
    accessToken = at;
    refreshToken = rt;
    if (u != null) user = u;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode({'accessToken': at, 'refreshToken': rt, 'user': user?.toJson()}));
  }

  Future<void> clear() async {
    accessToken = refreshToken = null;
    user = null;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.remove(_key);
  }
}

class Api {
  static final _client = http.Client();
  static final _s = Session.instance;
  static Future<void>? _refreshing;

  static Future<dynamic> _request(String path,
      {String method = 'GET', Object? body, bool auth = false, bool? retry, Map<String, String>? headers}) async {
    final canRetry = retry ?? method == 'GET';
    final attempts = canRetry ? 3 : 1;
    var refreshed = false;
    for (var i = 0;; i++) {
      final h = <String, String>{...?headers};
      if (body != null) h['Content-Type'] = 'application/json';
      if (auth) {
        if (!_s.loggedIn) throw ApiError(401, 'UNAUTHORIZED', '로그인이 필요해요.');
        h['Authorization'] = 'Bearer ${_s.accessToken}';
      }
      http.Response res;
      try {
        final req = http.Request(method, Uri.parse('$baseUrl$path'))..headers.addAll(h);
        if (body != null) req.body = jsonEncode(body);
        final streamed = await _client.send(req).timeout(const Duration(seconds: 10));
        res = await http.Response.fromStream(streamed).timeout(const Duration(seconds: 10));
      } on TimeoutException {
        if (i < attempts - 1) { await Future.delayed(Duration(milliseconds: 400 << i)); continue; }
        throw ApiError(0, 'TIMEOUT', '응답이 늦어지고 있어요. 잠시 뒤 다시 시도해 주세요.');
      } on SocketException {
        if (i < attempts - 1) { await Future.delayed(Duration(milliseconds: 400 << i)); continue; }
        throw ApiError(0, 'NETWORK', '네트워크 연결을 확인해 주세요.');
      } on http.ClientException {
        if (i < attempts - 1) { await Future.delayed(Duration(milliseconds: 400 << i)); continue; }
        throw ApiError(0, 'NETWORK', '네트워크 연결을 확인해 주세요.');
      }

      if ({429, 503, 504}.contains(res.statusCode) && i < attempts - 1) {
        final ra = int.tryParse(res.headers['retry-after'] ?? '') ?? 0;
        await Future.delayed(ra > 0 ? Duration(seconds: ra.clamp(1, 5)) : Duration(milliseconds: 400 << i));
        continue;
      }
      if (res.statusCode == 204) return null;
      Map<String, dynamic> data = {};
      try {
        final d = jsonDecode(utf8.decode(res.bodyBytes));
        if (d is Map<String, dynamic>) data = d;
      } catch (_) {}
      if (res.statusCode >= 200 && res.statusCode < 300) return data;

      final err = ApiError(res.statusCode, data['error'] ?? 'UNKNOWN',
          data['message'] ?? '잠시 문제가 생겼어요. 다시 시도해 주세요.', data);
      if (auth && res.statusCode == 401 && (err.code == 'TOKEN_EXPIRED' || err.code == 'INVALID_TOKEN') && !refreshed) {
        refreshed = true;
        await _refresh();
        i--;
        continue;
      }
      throw err;
    }
  }

  /// 동시에 여러 요청이 만료돼도 갱신은 한 번만
  static Future<void> _refresh() {
    return _refreshing ??= () async {
      try {
        final rt = _s.refreshToken;
        if (rt == null) throw ApiError(401, 'UNAUTHORIZED', '로그인이 필요해요.');
        final r = await _request('/v1/auth/refresh', method: 'POST', body: {'refreshToken': rt}, retry: true);
        await _s.set(r['accessToken'], r['refreshToken'], null);
      } on ApiError catch (e) {
        if (e.status == 401) {
          await _s.clear();
          throw ApiError(401, 'SESSION_EXPIRED', '로그인이 만료됐어요. 다시 로그인해 주세요.');
        }
        rethrow;
      } finally {
        _refreshing = null;
      }
    }();
  }

  static Future<List<Ticket>> popular() async =>
      ((await _request('/v1/tickets/popular'))['items'] as List).map((e) => Ticket.fromJson(e)).toList();

  static Future<(List<Ticket>, String?, int)> tickets({String? cursor, String? category}) async {
    final q = {'limit': '10', 'cursor': ?cursor, if (category != null && category.isNotEmpty) 'category': category};
    final r = await _request('/v1/tickets?${Uri(queryParameters: q).query}');
    return (
      (r['items'] as List).map((e) => Ticket.fromJson(e)).toList(),
      r['nextCursor'] as String?,
      (r['total'] ?? 0) as int,
    );
  }

  static Future<TicketDetail> ticket(String id) async =>
      TicketDetail.fromJson(await _request('/v1/tickets/${Uri.encodeComponent(id)}'));

  static Future<int> requestCode(String phone) async =>
      ((await _request('/v1/auth/phone/request', method: 'POST', body: {'phone': phone}))['resendAfter'] ?? 30) as int;

  static Future<String> verifyCode(String phone, String code) async =>
      (await _request('/v1/auth/phone/verify', method: 'POST', body: {'phone': phone, 'code': code}))['verificationToken'];

  static Future<bool> checkUsername(String u) async =>
      (await _request('/v1/auth/check-username?username=${Uri.encodeQueryComponent(u)}'))['available'] == true;

  static Future<void> _saveAuth(Map<String, dynamic> r) =>
      _s.set(r['accessToken'], r['refreshToken'], UserInfo.fromJson(r['user']));

  static Future<void> signup(Map<String, String> body) async =>
      _saveAuth(await _request('/v1/auth/signup', method: 'POST', body: body));

  static Future<void> login(String username, String password) async =>
      _saveAuth(await _request('/v1/auth/login', method: 'POST', body: {'username': username, 'password': password}));

  static Future<void> logout() async {
    final rt = _s.refreshToken;
    await _s.clear();
    if (rt != null) {
      _request('/v1/auth/logout', method: 'POST', body: {'refreshToken': rt}).catchError((_) => null);
    }
  }

  static Future<Reservation> reserve(String ticketId, String showId, int qty, String idemKey) async =>
      Reservation.fromJson(await _request('/v1/reservations',
          method: 'POST',
          body: {'ticketId': ticketId, 'showId': showId, 'quantity': qty},
          auth: true,
          retry: true,
          headers: {'Idempotency-Key': idemKey}));

  static Future<UserInfo> me() async => UserInfo.fromJson(await _request('/v1/me', auth: true));

  static Future<List<Reservation>> myReservations() async =>
      ((await _request('/v1/me/reservations', auth: true))['items'] as List).map((e) => Reservation.fromJson(e)).toList();
}

// ---------- 표시 도우미 ----------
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
