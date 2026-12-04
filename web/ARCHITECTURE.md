# 웹 구조 (기능별 폴더 + 커스텀 훅)

```
src/
  main.tsx  App.tsx          진입점, 라우트(HashRouter)
  index.css                  Figma 'Ticket' 색 변수와 같은 값 (:root)

  shared/                    기능에 상관없이 쓰는 것
    api/client.ts            request(): 타임아웃, 재시도(503·504·429, Retry-After), 토큰 갱신 단일화, ApiError
    api/session.ts           로그인 상태 저장소(localStorage) + useSession()
    lib/format.ts            won, kst, kstDate, maskPhone, statusLabel
    ui/index.tsx             Header, Spinner, ErrorBox, Badge, Poster, ProfileLink

  features/                  기능 하나에 폴더 하나: api · types · 훅 · 컴포넌트
    tickets/                 메인·상세
      api.ts types.ts
      usePopularTickets.ts   인기 티켓
      useTicketList.ts       전체 목록·카테고리·더 보기, 늦게 온 응답 무시
      useTicketDetail.ts     상세 + 회차·매수 선택(URL ?show=&qty= 에 보관)
      components/            PopularCard, TicketCard, ShowPicker
    auth/                    로그인·회원가입
      api.ts types.ts validators.ts redirect.ts RequireAuth.tsx
      useLogin.ts useSignup.ts
    reservations/            예약·내 프로필·내 예약
      api.ts types.ts summary.ts
      useReserve.ts          Idempotency-Key, 결과 needsLogin / reserved / failed
      useProfile.ts useMyReservations.ts
      components/ReservationRow.tsx

  pages/                     라우트 하나에 하나. 훅을 불러 컴포넌트를 배치하고 화면 이동만 한다
```

## 규칙
- **페이지는 조합만**: 상태와 API 호출은 기능 폴더의 훅에 있고, 페이지는 훅이 돌려준 값을 그리고 결과에 따라 이동한다.
  예) `useReserve().reserve()` 가 `needsLogin` 이면 페이지가 로그인 화면으로 보내고, 돌아오면 URL 의 회차·매수로 이어간다.
- **통신은 shared/api/client.ts 하나로**: 기능별 api.ts 는 주소와 타입만 적는다. 재시도·토큰 갱신 규칙은 한 곳에 있다.
- **규칙은 순수 함수로**: 입력 규칙(validators), 예약 요약(summary), 돌아갈 곳(redirect)은 React 없이 `npm test`(vitest)로 검사한다.

## 앱(MVC)과의 대응
| 웹 | 앱 |
|---|---|
| features/*/api.ts, types.ts, shared/api | Model: models/, services/ |
| 커스텀 훅 (useTicketDetail, useReserve …) | Controller: controllers/ (ChangeNotifier) |
| pages/, features/*/components | View: views/ |

## 왜 이 구조인가
- React 에는 Controller 객체를 따로 두는 관례가 없고, 커스텀 훅이 그 역할을 한다. 앱의 Controller 와 1:1 로 짝이 맞아 두 코드를 나란히 읽기 좋다.
- 기능별로 묶으면 예약에 관한 코드가 한 폴더에 모인다. 화면이 7개라 Redux 같은 전역 상태 라이브러리는 쓰지 않았다. 전역 상태는 로그인 하나뿐이라 useSyncExternalStore 로 충분하다.
