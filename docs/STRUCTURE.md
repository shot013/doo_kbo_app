# 앱 구조도

직관 앱(doo_kbo_app)이 어떻게 이루어져 있는지 그림으로 정리한 문서입니다. 개발자가 아니어도 따라갈 수 있게 썼습니다. 구조가 바뀌는 PR(화면·API·폴더·배포 방식의 추가나 변경)은 이 문서도 함께 고칩니다. 코드 규칙은 `docs/ARCHITECTURE.md`에 있습니다.

## 1. 전체 구성

```mermaid
flowchart LR
  user([사용자]) --> app[직관 앱<br/>Flutter, Android]
  app -- "경기·순위·기록·팀·선수 조회<br/>진입 차단 공지 확인 (2.1.0부터)<br/>기록 질문 (2.5.0부터)<br/>사용 지표 전송 (POST /app-events)" --> cf[CloudFront<br/>HTTPS 주소]
  cf --> server[운영 서버<br/>doo_kbo_scraping_server, EC2]
  old[2.0.0 이하 앱] -- "HTTP 15.164.113.221:3651" --> server
  server --> db[(PostgreSQL)]
  server -- 스크래핑 --> kbo[KBO·네이버 등<br/>외부 출처]
  app -- "화면 이동, 직관 체크" --> fa[Firebase Analytics]
  app -- 크래시 --> fc[Firebase Crashlytics]
  app <--> prefs[(휴대폰 저장소<br/>SharedPreferences)]
  app -- "강제 업데이트 공지의 확인" --> store[Play 스토어 앱 페이지]
  admin[관리자 웹<br/>doo_kbo_admin] --> cf
```

앱은 서버에서 야구 데이터를 받아 보여 주기만 합니다. 2.0.1부터는 CloudFront(HTTPS)를 거쳐 서버를 부르고, 이미 설치된 2.0.0 이하 앱은 기존 HTTP 주소를 계속 씁니다. MY팀과 직관 기록, 아직 보내지 못한 사용 지표는 휴대폰에만 저장합니다.

## 2. 화면 구성

```mermaid
flowchart TD
  shell[하단 탭 셸 MainShell] --> home[HOME]
  shell --> attend[나의 직관]
  shell --> standings[순위]
  shell --> records[기록]
  shell --> players[선수]
  home --> mode{오늘이나 지난 7일에<br/>경기가 있었나?}
  mode -- 예 --> seasonHome[시즌 홈]
  mode -- 아니오 --> offHome[비시즌 홈]
  offHome --> prep{1월 1일 이후이고<br/>다음 시즌 일정이 있나?}
  prep -- 예 --> openingHome[개막 준비 구성]
  openingHome -- 한 줄 링크 --> movements
  offHome --> movements[전력 보강 현황]
  offHome --> teamDetail
  offHome --> attend
  offHome --> records
  seasonHome --> teamDetail
  home --> preview[경기 프리뷰]
  home --> summary[경기 요약]
  home --> attend
  attend --> add[경기 추가]
  attend --> summary
  records --> playerDetail[선수 상세]
  shell -- 앱바 AI 질문 버튼 --> ask[기록 질문]
  ask -- 기록 탭에서 찾아보기 --> records
  players --> playerDetail
  standings --> teamDetail[팀 상세] --> playerDetail
```

하단 탭은 HOME, 나의 직관, 순위, 기록, 선수 순서입니다(2.2.0부터. 그전에는 나의 직관 대신 팀 탭이 있었고, 지금은 순위표의 팀 줄을 눌러 팀 상세로 갑니다). 다섯 탭이 함께 쓰는 앱바의 "AI 질문" 버튼은 어느 탭에서든 탭 없이 전체 화면인 기록 질문을 엽니다(2.5.1부터, 2.5.0에서는 기록 탭 제목 아래 카드, 7장). 기록 질문은 탭 밖의 최상위 경로(`/ask-record`)라 뒤로 가면 들어온 탭으로 돌아가고, 답을 못 찾았을 때의 "기록 탭에서 찾아보기"는 늘 기록 탭을 엽니다. 전력 보강 현황은 서버의 `GET /player-movements`(KBO 선수 이동 현황을 하루 두 번 수집한 것)를, 개막 카운트다운은 다음 시즌 `GET /games`의 첫 경기를 씁니다. 시즌 홈의 MY팀 카드는 `GET /standings`와 `GET /teams`(최근 5경기)를, MY팀 경기가 없는 날의 다음 경기는 `GET /games?teamCode=&status=SCHEDULED`를 씁니다(2.4.0). 끝난 오늘 경기 카드는 경기 요약으로, 나머지는 경기 프리뷰로 갑니다. HOME은 오늘의 경기와 최근 경기 결과로 시즌 홈(MY팀 카드 또는 MY팀 권유 카드, 오늘의 경기, 나의 직관, 최근 경기 결과)과 비시즌 홈(개막 카운트다운, 전력 보강 현황, MY팀 결산, 나의 직관 요약, 시즌 1위)을 고릅니다. 비시즌 홈은 다음 시즌 해의 1월 1일부터 개막 전날까지 다음 시즌 일정이 있으면 개막 준비 구성(큰 카운트다운, MY팀 개막 일정 또는 개막전 카드, 맨 아래 전력 보강 현황 한 줄)으로 바뀝니다(2.6.0). MY팀 개막 일정은 `GET /games?teamCode=&seasonYear=&series=REGULAR&limit=5`를 씁니다. 탭마다 상태를 따로 유지하고, 나머지 상세 화면은 탭 없이 전체 화면으로 열립니다. 라우트는 `lib/core/router/app_router.dart` 한 곳에 등록합니다. 진입 차단 공지 팝업은 라우트가 아니라 모든 화면 위에 뜨는 팝업입니다(6장).

## 3. 폴더와 계층

```mermaid
flowchart TD
  main[main.dart<br/>Firebase·저장소·지표 준비] --> appw[app.dart<br/>MaterialApp.router]
  appw --> router[core/router]
  subgraph feature["features/기능 이름"]
    pres[presentation<br/>화면, Riverpod provider] --> domain[domain<br/>entity, repository 약속, usecase]
    data[data<br/>model, datasource, repository 구현] --> domain
  end
  router --> pres
  data --> core[core<br/>Dio, 오류 종류, Result, 색, 공통 위젯]
```

기능마다 `presentation`(화면), `domain`(앱이 다루는 데이터와 규칙), `data`(서버·휴대폰 저장소와 주고받기) 세 층으로 나눕니다. `domain`은 다른 층을 모르는 순수 코드입니다. 기능 폴더: home, game, game_summary, standing, record, team, player, player_movement(전력 보강 현황), favorite_team, attendance, usage_metrics, entry_notice(진입 차단 공지), ask_record(기록 질문), main(탭 셸), example(새 기능 템플릿).

### 화면 색과 공통 부품 (3.0.0부터)

```mermaid
flowchart LR
  pick[MY팀 고르기<br/>휴대폰 저장] --> app[App<br/>AppTheme.light 팀 코드]
  app --> hero[HeroColors<br/>위쪽 면·강조색]
  hero --> screens[탭 화면, 기록 질문,<br/>전력 보강, 팝업·시트]
  team[팀 상세·선수 상세·<br/>전력 보강에서 고른 구단] --> tt[TeamTheme<br/>그 팀 색으로 덮음]
  tt --> hero
  widgets[core/widgets<br/>HeroPanel, AppCard, ToggleChip,<br/>SegmentedTabs, 상태 카드] --> screens
```

바탕·카드·글자 색은 고정이고(`AppColors`), 화면 위쪽 면과 강조색만 MY팀 색으로 바뀝니다. MY팀이 없으면 남보라입니다. 팀 하나를 다루는 화면은 `TeamTheme`으로 그 팀 색을 씁니다. 화면들은 `core/widgets`의 공통 부품(위쪽 면, 흰 카드, 칩, 묶음 버튼, 불러오는 중·오류·빈 상태 카드)을 조합해 만듭니다. 색 값과 글자 크기는 `docs/DESIGN_TOKENS.md`에 있습니다.

## 4. 데이터 조회 흐름

```mermaid
sequenceDiagram
  participant S as 화면
  participant P as Provider
  participant R as Repository
  participant D as RemoteDataSource (Dio)
  participant API as 서버 (CloudFront)
  S->>P: ref.watch
  P->>R: usecase 호출
  R->>R: 오프라인이면 바로 "네트워크 오류"
  R->>D: 요청
  D->>API: GET /games 등
  API-->>D: JSON 또는 오류(4xx, 5xx, CloudFront HTML 502/504)
  D-->>R: 모델 또는 ServerException
  R-->>P: Ok(데이터) 또는 Err(실패 종류)
  P-->>S: 로딩 / 데이터 / 오류 문구
```

서버 오류는 응답이 JSON이든 CloudFront가 서버 재시작 중에 주는 HTML 502/504든 모두 "서버 오류가 발생했습니다."로 보입니다. 실패한 요청은 사용 지표의 `api_error`로도 남습니다.

## 5. 사용 지표 전송 흐름 (2.0.1부터)

```mermaid
flowchart LR
  start[앱 시작] --> env{테스트 환경?<br/>디버그 빌드·에뮬레이터·Test Lab}
  env -- "예 (2.3.2부터)" --> off[지표를 만들지도<br/>보내지도 않음]
  env -- "아니오 또는 확인 실패" --> tracker[UsageTracker]
  nav[화면 이동<br/>UsageRouteObserver] --> tracker
  tab[하단 탭 전환<br/>MainShell] --> tracker
  act[직관 체크·해제<br/>MY팀 변경] --> tracker
  err[Flutter 오류<br/>API 요청 실패] --> tracker
  tracker --> queue[(휴대폰 큐<br/>최대 500개)]
  queue -- "앱 시작 직후, 60초마다,<br/>백그라운드로 갈 때<br/>100개씩 묶음" --> api[POST /app-events]
  api -- "2xx 또는 형식 오류 4xx: 큐에서 지움<br/>429·5xx·오프라인: 다음에 다시" --> queue
```

앱은 이벤트를 휴대폰에 모았다가 묶음으로 보냅니다. 보내지 못해도 앱 사용에는 영향이 없고, 7일이 지난 이벤트는 서버가 받지 않으므로 보내기 전에 버립니다. 이벤트 형식은 정책서 6.3 "사용 지표 수집 형식", 서버 명세는 지라 KAN-43 댓글에 있습니다. 설치마다 만든 익명 id(installId)만 쓰고 개인 정보는 보내지 않습니다.

2.3.2부터는 앱 시작 때 한 번, 디버그 빌드인지, 에뮬레이터인지, Google Play 사전 출시 테스트 같은 Firebase Test Lab 기기인지 확인해 하나라도 맞으면 그 실행 동안 지표를 모으지 않습니다(관리자 웹에 실사용자만 보이게, KAN-146). Test Lab 여부는 Android 쪽 `MainActivity`가 설정값 `firebase.test.lab`을 읽어 알려 줍니다. 확인이 실패하면 실사용자로 보고 보냅니다. 에뮬레이터에서 지표 전송을 확인할 때는 `--dart-define=FORCE_USAGE_METRICS=true`로 빌드합니다.

## 6. 진입 차단 공지 흐름 (2.1.0부터)

```mermaid
sequenceDiagram
  participant A as 앱 (EntryNoticeGate)
  participant H as HOME 화면
  participant API as 서버 GET /app-notices/active
  participant P as 팝업
  A->>H: 홈은 기다리지 않고 바로 그림
  A->>API: 앱을 켤 때, 백그라운드에서 돌아올 때<br/>platform, appVersion
  alt 3초 안에 공지가 옴
    API-->>A: notice (점검 / 강제 업데이트 / 그 외)
    A->>P: 닫을 수 없는 팝업 (바깥 터치·뒤로 가기 막음)
    P->>P: 확인(강제 업데이트는 업데이트) → 강제 업데이트면 Play 스토어를 열고 → 앱 종료
  else 공지 없음
    API-->>A: notice: null → 떠 있던 팝업이면 닫음
  else 3초 초과, 오류, 오프라인
    A->>A: 막지 않음 (떠 있던 팝업은 그대로)
  end
```

어떤 공지를 띄울지는 서버가 정하고(켜짐, 노출 기간, 강제 업데이트는 최소 버전), 앱은 받은 공지를 그대로 보여 줍니다. 서버가 답하지 않으면 앱을 막지 않고 평소처럼 들어갑니다. 팝업이 뜰 때와 확인을 누를 때 사용 지표(`entry_notice_shown`, `entry_notice_confirm`)를 남깁니다. 서버 명세는 지라 KAN-100 댓글, 화면 규칙은 정책서 4.6에 있습니다.

## 7. 기록 질문 흐름 (2.5.0부터)

```mermaid
sequenceDiagram
  participant S as 기록 질문 화면
  participant N as AskRecordNotifier
  participant L as 휴대폰 저장소
  participant API as 서버 POST /ask-record
  S->>N: 질문 보내기 (직접 입력 / 추천 질문 / 다시 시도)
  N->>N: 인터넷 연결 확인 → 끊겼으면 보내지 않고 안내 띠
  N->>API: installId, question (최대 100자, 30초까지 기다림)
  alt 답을 찾음 / 범위 밖 / 기록 없음
    API-->>N: 200 status, 답 문장, 근거 표(최대 10줄), 기준, seasonRange
    N->>S: 답 카드 + 도움 됐어요 / 이상해요 (POST /ask-record/:answerId/feedback)
  else 횟수 초과
    API-->>N: 429 limit, retryAfterSeconds
    N->>L: 하루 한도면 풀리는 시각 저장 → 다시 열어도 입력 잠김
    N->>S: 한도 카드 (분당 한도는 남은 초를 세는 버튼)
  else 서버 오류, 모델 꺼짐
    API-->>N: 503 등
    N->>S: 오류 카드 + 다시 시도
  end
```

질문을 SQL로 바꾸고 답을 만드는 일은 모두 서버가 합니다. 앱은 질문을 보내고 받은 결과 종류(`status`)대로 카드를 고를 뿐입니다. 추천 질문은 `GET /ask-record/suggestions`로 받고, 못 받으면 앱에 넣어 둔 기본 질문을 씁니다. 사용 지표는 `ask_submit`(보낼 때, 보낸 방법), `ask_answered`(결과 종류), `ask_failed`(한도 종류, 오류, 오프라인), `ask_feedback`(평가와 결과 종류)을 남깁니다. 서버 응답 형식은 지라 KAN-164 댓글, 화면은 킥오프 5603329의 확정 예상도에 있습니다.

## 8. 빌드와 배포

```mermaid
flowchart LR
  pr[기능 PR → develop] --> review[로컬 /verify + AI 리뷰어<br/>CI 없이 스쿼시 머지]
  rel[릴리스 PR develop → main] --> ci[CI: 포맷 → analyze → 테스트<br/>+ 릴리스 빌드 확인]
  rel -- "main 머지" --> deploy[deploy-play-store 잡]
  deploy --> num[fastlane: Play 최대 versionCode + 1<br/>= 빌드 번호]
  num --> aab[서명된 AAB 빌드]
  aab --> track[Play '테스트' 트랙 업로드]
  track -- "Play Console에서 수동" --> prod[프로덕션 출시]
```

develop으로 가는 기능 PR에서는 CI가 돌지 않습니다. 검사는 릴리스 PR과 main 머지 때 돕니다. 버전 이름(예: 2.0.1)은 `pubspec.yaml`의 `version`에서 올리고, 빌드 번호는 CI가 Play Console을 보고 정합니다. main에 머지하면 테스트 트랙까지 자동으로 올라가고, 프로덕션 출시는 Play Console에서 따로 합니다.
