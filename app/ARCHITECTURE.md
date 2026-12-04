# 앱 구조 (MVC)

```
lib/
  main.dart                 앱 시작, 저장된 로그인 불러오기, 테마
  theme.dart                Figma 'Ticket' 색 변수와 같은 값 (AppColors)

  models/                   M — 데이터 구조 (API 응답 → Dart 객체)
    ticket.dart             Ticket, Show, TicketDetail
    reservation.dart        Reservation (confirmed, isUpcoming)
    user.dart               UserInfo
  services/                 M — 데이터를 가져오고 보관하는 곳
    api_client.dart         Api: 타임아웃, 재시도, Idempotency-Key, 토큰 갱신 단일화, ApiError
    session.dart            Session: 토큰·사용자 저장(SharedPreferences), 로그인 상태 알림

  controllers/              C — 화면 하나에 하나. 상태 + 규칙. BuildContext 를 모른다
    base_controller.dart    화면이 닫힌 뒤 늦게 온 응답이 알림을 보내지 않게 막음
    home_controller.dart    인기·전체 목록, 카테고리, 다음 쪽, 늦게 온 응답 무시(_gen)
    detail_controller.dart  회차·매수·총액·버튼 문구, 예약 → NeedsLogin / Reserved / ReserveFailed
    login_controller.dart   로그인 → true/false
    signup_controller.dart  인증 요청·재요청 대기·확인, 아이디 중복 확인, 가입
    profile_controller.dart 내 정보, 예약 요약(확정·다가오는 공연·총 결제), 로그아웃
    my_reservations_controller.dart

  views/                    V — 그리기와 화면 이동만. Controller 를 ListenableBuilder 로 구독
    home_view.dart  detail_view.dart  login_view.dart  signup_view.dart
    done_view.dart  profile_view.dart  my_reservations_view.dart
    widgets/common.dart     Poster, StatusBadge, ErrorBox, ProfileButton

  utils/
    format.dart             won, kst, kstDate, maskPhone, statusLabel
    validators.dart         가입 입력 규칙 (API 문서와 같음)
```

## 규칙
- **View → Controller**: 사용자의 입력을 메서드 호출로 넘긴다 (`c.selectShow(id)`, `c.reserve()`).
- **Controller → View**: 상태를 바꾸고 `update()`(= notifyListeners) 로 알린다. View 는 `ListenableBuilder` 로 다시 그린다.
- **화면 이동은 View 가 한다**: Controller 는 결과만 돌려준다. 예) `reserve()` 가 `NeedsLogin` 이면 View 가 로그인 화면을 push 하고, 돌아오면 같은 Controller(같은 회차·매수)로 이어간다.
- **Controller 는 Model(Api, Session)만 부른다**: 화면 객체가 없어 `test/controllers_test.dart` 처럼 네트워크 없이 검사할 수 있다.

## 왜 MVC 인가
- 과제 규모(화면 7개)에서 상태 관리 라이브러리(Bloc, Riverpod) 없이 Flutter 기본 `ChangeNotifier` 만으로 나눌 수 있다.
- 예약 중복 방지 키, 늦게 온 응답 무시 같은 규칙이 화면 코드와 섞여 있으면 검사하기 어렵다. Controller 로 옮겨 단위 테스트로 확인한다.
