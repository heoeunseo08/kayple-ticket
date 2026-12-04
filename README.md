# 티켓 예약 앱(Flutter) · 웹(React)

케이플 과제. 같은 백엔드(`https://ticket.recruit.kayple.com`)로 같은 기능을 두 플랫폼에 구현했습니다.

```
app/  Flutter (Android) — MVC, 자세한 구조는 app/ARCHITECTURE.md
web/  React + Vite + TypeScript (모바일 폭) — 기능별 폴더 + 커스텀 훅, 자세한 구조는 web/ARCHITECTURE.md
```

## 실행 · 빌드

### 웹 (VS Code)
```bash
cd web
npm install
npm run dev        # http://localhost:5173
npm test           # 로직 단위 테스트 (vitest)
npm run build      # dist/ 생성 (정적 파일, HashRouter 라 어느 정적 호스팅이든 그대로 배포 가능)
```

### 앱 (Android Studio)
Android Studio 에서 `app/` 폴더를 열고 실행하거나:
```bash
cd app
flutter pub get
flutter run
flutter build apk --release   # build/app/outputs/flutter-apk/app-release.apk
```
Flutter 3.50 / Dart 3.14 기준.

## 배포
- 웹: `main` 에 push 하면 `.github/workflows/deploy-web.yml` 이 `web/` 을 빌드해 GitHub Pages 에 올립니다. HashRouter(`#/...`) + `base: './'` 라 하위 경로에서도 새로고침이 깨지지 않습니다.
- 앱: `flutter build apk --release` 결과물을 제출 양식에 첨부합니다.

## 디자인
- Figma 9개 화면(라이트): 메인 → 상세 → 로그인 → 회원가입(인증·입력) → 상세 복귀 → 예약 완료 → 내 프로필 → 내 예약
- 색은 Figma 변수와 같은 값을 웹 `index.css`(:root), 앱 `lib/theme.dart`(AppColors)에 둡니다.

## 한 것
- 메인: 인기 티켓(순위는 포스터 밖 제목 왼쪽), 전체 티켓(카테고리 필터, 커서 페이지네이션 — 웹 "더 보기", 앱 무한 스크롤 + 당겨서 새로고침)
- 상세: 회차·매수 선택, 총 결제 금액. 상태별 처리(판매 중 / 매진 / 오픈 예정 + 오픈 시각), 매진 회차 비활성, 매수 상한 = min(maxPerOrder, 남은 좌석)
- 비로그인 예약 → 로그인 → (회원가입) → **보던 상세 화면으로 복귀, 고른 회차·매수 유지**
  - 웹: 선택을 URL 쿼리(`?show=&qty=`)에 저장, 로그인 화면에 `from` 전달 후 `replace` 복귀
  - 앱: 로그인 화면을 상세 위에 push → `pop(true)` 로 복귀하므로 상세의 State 가 그대로 유지
- 회원가입: 이름/연락처/아이디/비밀번호, 문자 인증(요청·재요청 쿨다운·확인·남은 횟수), 아이디 중복 확인(디바운스), 클라이언트 입력 검증 + 서버 `fields` 오류 표시
- 로그인 / 로그아웃, 토큰 저장(웹 localStorage, 앱 SharedPreferences)
- 예약 완료 화면 → **내 프로필**(`GET /v1/me`: 이름·아이디·연락처 가림·가입일, 예약 확정/다가오는 공연/총 결제 요약, 로그아웃) → 내 예약 목록
- 시각은 모두 한국 시각(KST)으로 표시, 0원은 "무료"

### 불안정한 API 대응
- 모든 요청 10초 타임아웃
- **GET 은 503/504/429/네트워크 오류 시 최대 3회 재시도**(지수 백오프, 429 는 `Retry-After` 준수)
- **예약 POST 는 `Idempotency-Key` 를 붙여 재시도** → 응답 유실·타임아웃 후 재시도해도 중복 예약이 생기지 않음. 같은 회차·매수로 다시 누르면 같은 키, 선택을 바꾸면 새 키
- 그 외 POST(로그인·가입 등)는 재시도하지 않음
- 액세스 토큰 만료(`TOKEN_EXPIRED`) → 리프레시 후 원 요청 재시도. 동시 요청이 여러 개 만료돼도 refresh 는 한 번만(단일 Promise/Future 공유) — 리프레시 토큰이 회전되므로 중요
- 리프레시 실패 시 세션 정리 후 "다시 로그인" 안내
- 예약 실패(`SOLD_OUT`, `NOT_ENOUGH_SEATS`, `SHOW_NOT_FOUND`, `NOT_ON_SALE_YET`) 시 서버 메시지 표시 + 상세 재조회로 남은 좌석 갱신
- 화면마다 로딩/오류/빈 상태 + "다시 시도" 버튼

## 못 한 것 / 아쉬운 점
- 예약 취소(과제 범위 밖), 예약 상세 화면
- 내 예약 목록 50건 초과 페이지네이션(API 미지원)
- 앱 상세에서 로그인 후 자동 예약까지는 하지 않고 "이어서 진행" 안내 후 사용자가 다시 누르게 함(결제 금액을 다시 확인하도록 의도)
- 테스트 코드

## AI가 만든 코드에서 직접 판단해 고친 부분
- (작성 예정 — 본인 작업 내용으로 채워 주세요)

## 직접 확인한 것
### 웹
- Chromium(Playwright, 390×844)에서 실제 API로 전체 흐름: 메인 → 상세(회차·2매 선택, 220,000원) → 예약하기 → 로그인 화면 → 회원가입(인증 000000, 아이디 중복 확인) → **같은 상세·같은 선택으로 복귀** → 예약 → 예약 완료 → 내 프로필(아이디·가린 연락처·가입일·예약 요약) → 내 예약(로그아웃 버튼 없음) → 프로필에서 로그아웃 → 재로그인
- 진행 중 503 응답이 여러 번 왔으나 자동 재시도로 끝까지 진행
- 배포 주소(GitHub Pages)는 페이지·JS·CSS 가 200 으로 내려오고 JS 가 과제 API 주소를 쓰는 것까지 확인. 배포 주소에서 전체 흐름을 눌러 본 것은 아님
- `npm test`(vitest) 10개 통과: 입력 규칙, 예약 요약, 로그인 뒤 돌아갈 곳, 표시 형식

### 앱
- **Android 에뮬레이터(Medium Phone, Android 17 / API 37, macOS)** 에서 통합 테스트 `integration_test/app_flow_test.dart` 통과(29초): 메인 → 판매 중 티켓 상세 → 회차·2매 선택 → 예약하기 → 로그인 화면 → 회원가입(인증 000000) → 보던 상세로 복귀(회차·매수·총액 유지) → 예약 → 예약 완료 → 내 프로필 → 내 예약 → 로그아웃
- 단위·위젯 테스트 72개 통과(`flutter test test/`). 이 중 10개는 네트워크 없이 Controller 규칙(매수 상한, 총액, 비로그인 예약, 프로필 요약, 가입 버튼 조건)을 검사
- `flutter analyze` 오류·경고 없음, `flutter build apk --release` 빌드
- 통합 테스트로 찾아 고친 버그: 상세 화면 포스터 배경에 음수 여백을 줘서 상세 화면이 열리다 오류로 멈추던 문제
- 실기기(휴대폰)에서는 아직 확인하지 않음

### 확인하지 않은 것
- 토큰 만료(10분) 뒤 자동 갱신, 예약 응답 유실 뒤 같은 키로 재전송, 429 처리 — 코드에는 있으나 일부러 재현해 보지는 않음
- Chromium 이외 브라우저(Safari 등)
