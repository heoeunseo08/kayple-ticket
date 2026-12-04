# 티켓 예약 앱 테스트 스크립트

Flutter 앱(`app/`)의 자동 테스트와 Android Studio 실기기·에뮬레이터 수동 테스트 절차입니다.
근거 표기: **[과제]** = 과제 안내 "만들 기능", **[API]** = 과제 안내의 티켓 예약 API 문서 항목.

---

## 1. 테스트 구성

| 종류 | 위치 | 네트워크 | 실행 위치 |
|---|---|---|---|
| 단위 테스트 | `test/format_test.dart` — `won()`, `kst()`(UTC→KST, 요일, 날짜·연도 넘김, `year` 옵션), `statusLabel` | 안 씀 | PC (`flutter test`) |
| 단위 테스트 | `test/model_test.dart` — `Ticket`/`TicketDetail`/`Reservation`/`UserInfo.fromJson`(포스터 null, 빠진 값 기본값, 무료), `ApiError.fields` | 안 씀 | PC |
| 단위 테스트 | `test/signup_rules_test.dart` — 연락처·아이디·비밀번호 규칙 경계값 | 안 씀 | PC |
| 단위 테스트 | `test/session_test.dart` — 로그인 정보 저장·복원(앱 재시작 후 유지), 로그아웃, 깨진 저장값, 비로그인 예약 차단 | 안 씀 (SharedPreferences 목) | PC |
| 위젯 테스트 | `test/widgets_test.dart` — `StatusBadge` 3가지 상태 색, `ErrorBox` 다시 시도, `Poster` 대체 이미지 | 안 씀 | PC |
| 위젯 테스트 | `test/screens_test.dart` — 로그인 빈 값 안내, 회원가입 입력 안내·버튼 비활성 | 안 씀 | PC |
| 통합 테스트 | `integration_test/app_flow_test.dart` — 실제 API로 메인 → 상세 → 회원가입 → 상세 복귀(선택 유지) → 예약 → 완료 → 내 예약 → 로그아웃 | **실제 API** | 실기기·에뮬레이터 |

테스트를 위해 바꾼 앱 코드: `lib/screens/signup.dart` 파일 **끝에** `isValidPhone`·`isValidUsername`·`isValidPassword` 세 함수(`@visibleForTesting`)를 덧붙였습니다. 기존 규칙(`_rePhone`, `_reUser`, `_rePw`)을 그대로 부르기만 하며 화면 동작은 바뀌지 않았고, 위쪽 줄 번호도 그대로입니다. `pubspec.yaml`의 `dev_dependencies`에 `integration_test`(sdk: flutter)를 추가했습니다.

---

## 2. Android Studio에서 열기

1. **플러그인**: Settings(macOS는 Android Studio > Settings) > Plugins > Marketplace에서 **Flutter** 설치(**Dart**가 함께 설치됨) → 재시작.
2. **프로젝트 열기**: File > Open → 저장소의 **`app` 폴더**를 엽니다(저장소 루트가 아님. `pubspec.yaml`이 있는 폴더).
3. **SDK 경로**:
   - Settings > Languages & Frameworks > **Flutter** > Flutter SDK path = 내 PC의 Flutter SDK 폴더(예: `C:\src\flutter`, `~/flutter`). Flutter 3.50 이상(Dart 3.14) 필요.
   - Dart SDK path는 보통 `<Flutter SDK>/bin/cache/dart-sdk`로 자동 설정됩니다.
   - Android SDK: Settings > Languages & Frameworks > Android SDK에서 설치 경로 확인. `android/local.properties`(git에 안 올라감)는 `flutter pub get` 때 내 PC 경로로 다시 만들어집니다. 다른 PC 경로가 남아 있으면 지우고 다시 `flutter pub get`.
4. 편집기 위 배너의 **Pub get** 또는 터미널에서 `flutter pub get`.
5. 터미널에서 `flutter doctor`로 Android toolchain·라이선스 확인(`flutter doctor --android-licenses`).

## 3. 기기 선택

- **에뮬레이터**: Tools > Device Manager > Create Virtual Device → Pixel 계열, API 34 이상 이미지 → ▶로 실행.
- **실기기**: 휴대폰 설정 > 휴대폰 정보 > 빌드 번호 7번 눌러 개발자 옵션 켜기 → 개발자 옵션 > USB 디버깅 켜기 → USB 연결 후 "USB 디버깅 허용".
- 툴바의 기기 선택 목록(Flutter Device Selection)에서 기기를 고릅니다. 터미널: `flutter devices`.
- 앱이 `https://ticket.recruit.kayple.com`에 붙으므로 기기에 인터넷이 되어야 합니다(매니페스트에 INTERNET 권한 있음).

## 4. 실행과 디버그

- 실행 구성 `main.dart`(없으면 Run > Edit Configurations > + > Flutter, Dart entrypoint = `lib/main.dart`).
- **Run**(Shift+F10) / **Debug**(Shift+F9). 코드 수정 뒤 Hot Reload(Ctrl+\\ 또는 저장), 상태를 지우려면 Hot Restart.
- Flutter Inspector(오른쪽 탭)로 위젯 트리, Debug 창의 Variables로 값 확인. 네트워크 요청 확인은 DevTools > Network.

### 추천 브레이크포인트 (현재 코드의 실제 줄 번호)

| 파일:줄 | 위치 | 확인할 것 |
|---|---|---|
| `lib/api.dart:143` | `_request` 재시도 루프 `for (var i = 0;; i++)` | `i`(시도 횟수), `attempts`(GET·예약은 3, 그 밖 POST는 1), `path` |
| `lib/api.dart:156`, `:159` | `on TimeoutException` / `on SocketException` | 10초 타임아웃·비행기 모드에서 재시도 후 `TIMEOUT`/`NETWORK` 오류 |
| `lib/api.dart:167` | 429·503·504 재시도 분기 | `res.statusCode`, `retry-after` 헤더, 대기 시간 |
| `lib/api.dart:182` | 401 `TOKEN_EXPIRED`/`INVALID_TOKEN` → 토큰 갱신 | `refreshed` 플래그(한 번만), 갱신 뒤 같은 요청 재시도 |
| `lib/api.dart:193`, `:198`, `:203` | `_refresh()` / refresh 호출 / `SESSION_EXPIRED` | 동시 요청 때 갱신 1회(`_refreshing`), 리프레시 실패 시 로그아웃 |
| `lib/api.dart:254` | `Api.reserve` | 본문(ticketId, showId, quantity), `Idempotency-Key` |
| `lib/api.dart:102` | `Session.load` | 앱 재시작 때 저장된 로그인 복원 |
| `lib/screens/detail.dart:48` | `_reserve()` 시작 | 고른 회차 `show`, `qty` |
| `lib/screens/detail.dart:51`–`55` | 비로그인 → 로그인 화면 push, 돌아와서 스낵바 | `ok == true`일 때만 스낵바, `showId`·`qty` 유지 |
| `lib/screens/detail.dart:59` | 멱등 키 생성 | 같은 선택으로 다시 누르면 같은 `_idemKey` |
| `lib/screens/detail.dart:62`, `:66` | `Api.reserve` 호출 / 오류 처리 | `e.code`(SOLD_OUT, NOT_ENOUGH_SEATS, SESSION_EXPIRED…) |
| `lib/screens/detail.dart:42` | `maxQty` | `min(회차 남은 좌석, maxPerOrder)` |
| `lib/screens/login.dart:18`, `:22`, `:26` | `_submit()` / `Api.login` / `TOO_MANY_ATTEMPTS` | 빈 값 검사, 실패 메시지, `retryAfter` |
| `lib/screens/login.dart:36` | 회원가입 성공 → 로그인 화면도 닫기 | `ok == true` |
| `lib/screens/signup.dart:44`, `:52` | `_requestCode()` / `RESEND_TOO_SOON` | `resendAfter`, `retryAfter` |
| `lib/screens/signup.dart:59`, `:67` | `_verify()` / `CODE_MISMATCH` | `remainingAttempts` |
| `lib/screens/signup.dart:76` | `_onUsername()` 500ms 디바운스 중복 확인 | `userOk` |
| `lib/screens/signup.dart:93`, `:97` | `_submit()` / `Api.signup` | `fields`(USERNAME_TAKEN 등) |
| `lib/screens/my.dart:31` | `_logout()` | 저장소 비우고 메인으로 |

---

## 5. 자동 테스트 실행

### PC에서 단위·위젯 테스트 (기기 불필요, 네트워크 불필요)

- Android Studio: 프로젝트 창에서 `test` 폴더 우클릭 > **Run 'tests in test'**. 파일 하나는 `main()` 옆 ▶, 테스트 하나는 `test(...)`/`testWidgets(...)` 옆 ▶.
- 터미널(`app` 폴더): `flutter test` (또는 `flutter test test/`)

### 실기기·에뮬레이터에서 통합 테스트 (실제 API 호출)

- 기기를 고른 뒤 `integration_test/app_flow_test.dart`를 열고 `main()` 옆 ▶ > Run. (Debug로 실행하면 앱 코드 브레이크포인트에서 멈춥니다.)
- 터미널: `flutter test integration_test/app_flow_test.dart -d <기기 ID>` (`flutter devices`로 ID 확인, 예: `emulator-5554`)
- 실행할 때마다 새 계정(아이디 `qa…`, 연락처 `010`+랜덤 8자리)을 만들고 **tk_1001(밤하늘 라이브: 겨울 콘서트)** 첫 번째 예매 가능 회차를 2매 실제 예약합니다. 계정과 예약은 14일 뒤 서버에서 지워집니다 [API].
- API가 가끔 느리거나 503을 주므로 `pumpAndSettle` 대신 `waitFor()`(200ms마다 확인, 최대 45초, 예약은 60초)로 기다립니다. 테스트 전체 제한 5분.
- 실패하면 메시지에 "45초 안에 나타나지 않음: …"처럼 기다리던 화면 요소가 나옵니다. 서버 일시 장애일 수 있으니 한 번 더 돌려 보세요. tk_1001이 매진되면 파일 위쪽 `ticketId`/`ticketTitle`을 판매 중인 다른 티켓으로 바꿉니다.

### 실행 결과 (2026-12-04, Linux, Flutter 3.50.1 / Dart 3.14.0)

| 명령 | 결과 |
|---|---|
| `flutter analyze` | 오류 0, 경고 0, info 11 — 모두 `deprecated_member_use`("package:flutter/material.dart는 deprecated, material_ui 사용 권장"). lib 8개 파일은 원래 있던 것이고, 테스트 파일 3개(`integration_test/app_flow_test.dart`, `test/screens_test.dart`, `test/widgets_test.dart`)는 앱 코드와 같은 위젯 클래스를 찾기 위해 같은 import를 씀. info도 있으면 `flutter analyze` 종료 코드가 1이 됨 |
| `flutter test test/` | **57개 모두 통과** (`All tests passed!`, 약 3초) |
| `flutter test integration_test/app_flow_test.dart -d flutter-tester` | **1개 통과** (약 30초, 두 번 실행해 두 번 통과). Android 기기가 없는 환경이라 **PC의 헤드리스 Flutter 테스터에서 실제 API로** 돌린 결과입니다. Android 실기기·에뮬레이터에서는 아직 돌리지 않았습니다 |

---

## 6. 수동 테스트 시나리오

미리 준비: 테스트 계정 하나(아래 N-05에서 만든 것), 테스트 티켓 — tk_1001 판매 중, tk_1005 회차마다 남은 좌석 2석(2026-12-04 기준), tk_1006 매진, tk_1008 포스터 없음·긴 제목, tk_1011 오픈 예정(2026-12-07 14:00 KST 오픈), tk_1013 무료 전시. 데이터는 다른 지원자 예약으로 바뀔 수 있습니다.

### 6.1 정상 흐름

| ID | 화면 | 절차 | 기대 결과 | 근거 |
|---|---|---|---|---|
| N-01 | 메인 | 앱 실행 | "지금 인기 있는 티켓"에 가로 목록 6개(1~6 순위 숫자), 아래 "전체 티켓 16"과 목록. 각 행에 포스터, 카테고리·상태 배지, 제목, 장소, 다음 회차(한국 시각), 최저가(`99,000원~`) | [과제] 메인 화면 / [API] GET /v1/tickets/popular, GET /v1/tickets |
| N-02 | 메인 | 카테고리 칩 "콘서트"→"전시"→"전체" | 목록이 해당 카테고리만으로 바뀌고 개수가 갱신됨. 빠르게 바꿔도 이전 응답이 섞이지 않음 | [API] category 쿼리 |
| N-03 | 메인 | 목록 끝까지 스크롤 / 아래로 당겨 새로고침 | 10개 뒤 다음 쪽이 이어 붙고 중복 없음. 당기면 인기·목록 모두 다시 받음 | [API] limit 10, nextCursor |
| N-04 | 상세 | tk_1001 누르기 → 회차 하나 → + 한 번 | 회차 시각이 한국 시각(예: `12월 4일 (금) 19:30`), 가격·"N석 남음". 고른 회차는 보라 테두리. "2매", 총 결제 금액 = 회차 가격×2, 버튼 "예약하기" | [과제] 회차·매수 → 총 결제 금액 / [API] 시각은 UTC → 한국 시각 |
| N-05 | 로그인 → 회원가입 | 비로그인 상태로 예약하기 → "회원가입" → 이름, 연락처(010+8자리) → 인증 요청 → 000000 → 확인 → 아이디·비밀번호·확인 → 가입하기 | 로그인 화면 위에 "예약하려면 로그인해 주세요. 로그인하면 보던 화면으로 돌아가요." 인증 뒤 "✓ 연락처 인증을 마쳤어요.", 연락처 칸 잠김. 아이디 입력 후 "사용할 수 있는 아이디예요." 가입하기가 켜짐 | [과제] 회원가입 4항목, 문자 인증 000000 / [API] phone/request, verify, check-username, signup |
| N-06 | 상세 | N-05 가입 직후 | 같은 티켓 상세로 돌아오고 스낵바 "로그인했어요. 예약을 이어서 진행해 주세요." 회차·매수·총 결제 금액이 그대로. 자동 예약은 하지 않음 | [과제] 로그인·가입 후 보던 상세로 돌아와 예약을 이어서 |
| N-07 | 완료 | 예약하기 | "예약 중…" 뒤 "예약이 완료됐어요", 예약 번호(rsv_…), 관람 일시(연도 포함 한국 시각), 매수, 결제 금액. 뒤로 화살표 없음 | [과제] 예약 완료 화면 / [API] POST /v1/reservations |
| N-08 | 내 예약 | "내 예약 보기" | "이름님 (아이디)", 방금 예약이 맨 위에 "예약 확정" 배지와 함께 | [과제] 내 예약 / [API] GET /v1/me/reservations 최신순 |
| N-09 | 로그인 | 로그아웃 → 메인 오른쪽 위 "로그인" → 아이디·비밀번호 | 로그아웃 뒤 메인, 버튼이 "로그인". 다시 로그인하면 이전 화면(메인)으로, 버튼이 "내 예약" | [과제] 로그인·로그아웃 / [API] login, logout |

### 6.2 상품 상태·데이터 예외

| ID | 화면 | 절차 | 기대 결과 | 근거 |
|---|---|---|---|---|
| E-01 | 메인·상세 | 매진 tk_1006 "시간 여행자의 편지" 열기 | 목록에서 흐리게, 회색 "매진" 배지. 상세에 "모든 회차가 매진됐어요.", 회차가 흐리고 "매진"으로 표시·선택 안 됨, +/- 꺼짐, 버튼 "매진"(누를 수 없음) | [API] status SOLD_OUT |
| E-02 | 상세 | 오픈 예정 tk_1011 열기 | 파란 "오픈 예정" 배지, "2026년 12월 7일 (월) 14:00에 예매가 열려요."(saleOpensAt 05:00Z → KST), 회차 선택 안 됨, 버튼 "오픈 예정"(꺼짐) | [API] COMING_SOON, saleOpensAt |
| E-03 | 메인·상세·완료 | 포스터 없는 tk_1008 | 이미지 대신 보라 그라데이션에 제목 앞 두 글자("어쿠"). 긴 제목이 목록·상세에서 줄바꿈되고 레이아웃이 깨지지 않음 | [API] posterUrl null |
| E-04 | 상세·완료 | 무료 tk_1013 → 회차·2매 → 예약 | 가격이 "무료"(`~` 없음), 총 결제 금액 "무료", 완료·내 예약의 결제 금액도 "무료" | [API] 금액 0이면 무료 |
| E-05 | 상세 | tk_1001 회차 고르고 +를 계속 누름 | 4매에서 + 꺼짐, 옆에 "1회 최대 4매" | [API] maxPerOrder, 매수 1~4 |
| E-06 | 상세 | tk_1005(회차별 2석) 회차 고르고 + | 2매에서 + 꺼짐(남은 좌석과 최대 매수 중 작은 값). 3매 이상 고른 뒤 남은 좌석이 적은 회차로 바꾸면 매수가 자동으로 줄어듦 | [API] shows[].remaining |
| E-07 | 상세 | (두 기기) 같은 회차를 한쪽에서 먼저 매진시키거나 남은 좌석보다 많이 예약 | 버튼 위에 빨간 오류(서버 메시지, NOT_ENOUGH_SEATS면 "남은 좌석이 N석이에요. 매수를 줄여 주세요."), 상세가 새로 고쳐져 남은 좌석이 갱신 | [API] 409 SOLD_OUT, NOT_ENOUGH_SEATS |
| E-08 | 상세 | 상세 화면에서 아래로 당기기 | 회차 남은 좌석이 갱신, 선택은 유지 | [API] 상품·회차마다 상태가 다름 |

### 6.3 회원가입·로그인 예외

| ID | 화면 | 절차 | 기대 결과 | 근거 |
|---|---|---|---|---|
| A-01 | 회원가입 | 연락처 `0101234`(짧음) 또는 `01112345678` → 인증 요청 | 서버 호출 없이 "010으로 시작하는 숫자 11자리를 입력해 주세요." 하이픈·문자는 입력 즉시 지워짐 | [API] phone 숫자 11자리, 010 |
| A-02 | 회원가입 | 인증 요청 직후 버튼 관찰 | "재요청 30초"부터 1초씩 줄고 그동안 꺼짐. 0이 되면 "재요청"으로 켜짐. (다른 기기에서 같은 번호로 30초 안에 요청하면 서버 RESEND_TOO_SOON 메시지와 남은 초로 다시 카운트) | [API] resendAfter 30, 429 RESEND_TOO_SOON |
| A-03 | 회원가입 | 인증번호 `123456` → 확인 | "인증번호가 맞지 않아요. (남은 횟수 4회)" — 틀릴 때마다 1씩 줄어듦 | [API] CODE_MISMATCH remainingAttempts |
| A-04 | 회원가입 | 인증번호를 5번 틀림 | 서버 메시지 표시, 인증번호 칸이 사라지고 다시 인증 요청해야 함 | [API] 429 TOO_MANY_ATTEMPTS |
| A-05 | 회원가입 | 인증 요청 후 180초 넘게 기다렸다가 000000 확인 | 서버의 만료 메시지, 인증번호 칸이 사라져 재요청 필요 | [API] CODE_EXPIRED, 180초 |
| A-06 | 회원가입 | 이름 1자 / 21자 | "이름은 2~20자로 입력해 주세요." (입력칸은 20자에서 막힘), 가입하기 꺼짐 | [API] name 2~20자 |
| A-07 | 회원가입 | 아이디 `AB`, `1abc`, `gil_dong` | 대문자는 소문자로 바뀌고, "영문 소문자로 시작하는 4~20자(영문 소문자, 숫자)로 입력해 주세요." | [API] username 규칙 |
| A-08 | 회원가입 | 이미 있는 아이디(N-05에서 만든 것) 입력 | 0.5초 뒤 "이미 있는 아이디예요.", 가입하기 꺼짐. (확인 사이에 남이 먼저 가입하면 가입하기 때 서버 USERNAME_TAKEN 설명이 아이디 아래 표시, 인증은 유지되어 아이디만 바꿔 다시 가입 가능) | [API] check-username, 409 USERNAME_TAKEN, 실패 시 같은 인증 토큰 재사용 |
| A-09 | 회원가입 | 비밀번호 `abcdefgh`, `12345678`, `test123`(7자) / 확인 불일치 | "영문과 숫자를 모두 넣어 8~64자로 입력해 주세요." / "비밀번호가 같지 않아요.", 가입하기 꺼짐 | [API] password 영문+숫자 8~64자 |
| A-10 | 회원가입 | 인증 후 10분 넘게 두었다가 가입하기 | 서버 메시지 표시, 인증이 풀려 연락처 재인증 필요 | [API] VERIFICATION_EXPIRED |
| A-11 | 로그인 | 빈 값으로 로그인 | "아이디와 비밀번호를 입력해 주세요." (서버 호출 없음) | [과제] 실제 서비스처럼 |
| A-12 | 로그인 | 틀린 비밀번호로 계속 로그인 | 처음에는 서버의 INVALID_CREDENTIALS 메시지(아이디 또는 비밀번호가 틀렸다는 안내)가 비밀번호 아래 빨간 글씨로. 5분 안에 5번 틀리면 서버의 TOO_MANY_ATTEMPTS 메시지 + "(N초 뒤 다시 시도)" — N은 서버 retryAfter | [API] 401 INVALID_CREDENTIALS, 429 TOO_MANY_ATTEMPTS retryAfter |

### 6.4 네트워크·세션·내비게이션

| ID | 화면 | 절차 | 기대 결과 | 근거 |
|---|---|---|---|---|
| S-01 | 메인 | 비행기 모드 켜고 앱 실행(또는 당겨서 새로고침) | 몇 초(3회 시도) 뒤 빨간 상자 "네트워크 연결을 확인해 주세요." + "다시 시도". 비행기 모드 끄고 다시 시도 → 정상 로드 | [과제] API가 가끔 실패 |
| S-02 | 상세 | 회차·매수 고른 뒤 비행기 모드 → 예약하기 | 버튼 위 "네트워크 연결을 확인해 주세요.", 선택 유지. 비행기 모드 끄고 다시 예약하기 → 예약 1건만 생김(같은 Idempotency-Key). 내 예약에서 중복 없음 확인 | [API] Idempotency-Key |
| S-03 | 전체 | 느린 네트워크(에뮬레이터 Extended controls > Cellular > Network type: EDGE/GPRS) | 로딩 표시 뒤 결과. 10초 넘게 응답이 없으면 재시도 후 "응답이 늦어지고 있어요. 잠시 뒤 다시 시도해 주세요." | [API] 504 GATEWAY_TIMEOUT |
| S-04 | 전체 | 여러 화면을 빠르게 오가며 사용(가끔 503) | 503·429는 사용자에게 안 보이고 자동 재시도로 성공. 계속 실패하면 서버의 한국어 메시지 + 다시 시도 | [API] 503 TEMPORARILY_UNAVAILABLE, 429 Retry-After |
| S-05 | 상세 | 로그인 → 앱을 켠 채 **10분 이상** 대기 → 회차 골라 예약하기 | 오류 없이 예약 완료(앱이 401 TOKEN_EXPIRED를 받고 토큰을 새로 받아 같은 요청을 다시 보냄). Debug로 `api.dart:182` 확인 | [API] 액세스 토큰 10분, POST /v1/auth/refresh |
| S-06 | 내 예약 | 로그인 → 10분 이상 대기 → 내 예약 | 목록이 정상으로 뜸(토큰 자동 갱신) | [API] TOKEN_EXPIRED |
| S-07 | 상세 | 리프레시 실패 재현: Debug 실행 → `detail.dart:62`에 브레이크포인트 → 예약하기 → 멈추면 Variables(또는 Evaluate)에서 `Session.instance.accessToken`과 `refreshToken`을 `"x"`로 바꾸고 계속 | "로그인이 만료됐어요. 다시 로그인해 주세요.", 로그아웃 상태가 됨. 예약하기를 다시 누르면 로그인 화면 → 로그인 뒤 상세 복귀 | [API] 401 INVALID_REFRESH_TOKEN, REFRESH_TOKEN_EXPIRED |
| S-08 | 메인 | 로그인 상태에서 앱 완전히 종료(최근 앱에서 밀기) → 다시 실행 | 메인 오른쪽 위가 "내 예약", 내 예약 목록이 뜸(로그인 유지) | [API] 리프레시 토큰 14일 |
| S-09 | 로그인 | 상세에서 예약하기 → 로그인 화면에서 뒤로가기(시스템 뒤로/←) | 같은 상세로 돌아오고 선택 유지, 스낵바 없음, 로그인 안 된 상태 | [과제] 보던 화면으로 |
| S-10 | 회원가입 | 회원가입에서 뒤로가기 | 로그인 화면으로 돌아감(안내 문구 그대로). 한 번 더 뒤로 → 상세 | [과제] |
| S-11 | 완료 | 예약 완료 화면에서 시스템 뒤로가기 | 상세가 아니라 메인으로 감(상세는 완료 화면으로 교체되어 같은 예약을 다시 누를 수 없음). "홈으로" 버튼도 메인 | [과제] 예약 완료 화면 |
| S-12 | 내 예약 | 완료 → 내 예약 보기 → 뒤로가기 | 메인으로 감 | [과제] |
| S-13 | 메인 | 메인에서 뒤로가기 | 앱이 닫힘(Android 기본 동작) | — |

---

## 7. 결과 기록 양식

| ID | 기기/OS | 결과(통과/실패) | 메모(스크린샷, 재현 절차) |
|---|---|---|---|
| N-01 | | | |
