# 직관 (JIKGWAN)

> 앱, 서버, 관리자 웹, 수집, 배포를 묶은 전체 구조는 [서버 README](https://github.com/shot013/doo_kbo_scraping_server#전체-구조)에 있습니다.

KBO 경기 일정과 결과, 순위, 선수 기록, 그리고 내가 다녀온 경기(직관) 기록을 한곳에서 볼 수 있고, 궁금한 기록을 말로 물어볼 수도 있는 Android 앱입니다. Google Play에 출시해서 운영하고 있습니다.

[Google Play에서 보기](https://play.google.com/store/apps/details?id=com.kbo.app) | [API 서버 저장소](https://github.com/shot013/doo_kbo_scraping_server) | [관리자 웹 저장소](https://github.com/shot013/doo_kbo_admin)

<table>
  <tr>
    <td align="center" width="25%"><img src="docs/images/app-home.png" width="200" alt="홈 화면" /></td>
    <td align="center" width="25%"><img src="docs/images/app-ask-record.png" width="200" alt="AI 기록 질문 화면" /></td>
    <td align="center" width="25%"><img src="docs/images/app-player-monthly.png" width="200" alt="선수 상세 월별 타율 그래프 화면" /></td>
    <td align="center" width="25%"><img src="docs/images/app-my-attendance.png" width="200" alt="나의 직관 화면" /></td>
  </tr>
  <tr>
    <td align="center"><b>홈</b><br />MY팀 순위와 오늘 경기<br />1월부터는 개막 카운트다운과 MY팀 개막 일정</td>
    <td align="center"><b>AI 기록 질문</b><br />말로 물으면 답과 근거 표</td>
    <td align="center"><b>선수 상세</b><br />월별 타율과 평균자책 그래프, 상대별 기록</td>
    <td align="center"><b>나의 직관</b><br />다녀온 경기 체크와 직관 승률</td>
  </tr>
</table>

화면 이미지는 3.0.0 화면 코드를 위젯 테스트로 그려 만들었고, 경기 결과와 선수 기록은 예시 데이터입니다.

## 주요 기능

- **홈**: MY팀을 고르면 화면 위쪽이 팀 색으로 바뀌고 순위, 최근 5경기, 오늘 경기가 먼저 나옵니다. 비시즌에는 전력 보강 현황을, 1월 1일부터 개막 전까지는 개막 카운트다운과 MY팀 개막 첫 5경기를 보여 줍니다.
- **AI 기록 질문**: 어느 탭에서든 앱바의 "AI 질문"을 눌러 물어볼 수 있습니다. 서버가 질문을 SQL로 바꿔 DB에서 찾은 값으로 답하고, 앱은 답과 함께 근거 표를 보여 줍니다. 답할 수 없는 질문과 기록이 없는 질문은 구분해서 안내합니다. 동작 방식은 [서버 README](https://github.com/shot013/doo_kbo_scraping_server#기록-질문-llm-text-to-sql)에 있습니다.
- **경기**: 끝난 경기는 이닝별 점수와 득점 장면, 투수 교체, 대타로 요약하고, 경기 전에는 선발투수와 팀 전력을 비교합니다.
- **기록과 선수**: 순위표, 타자와 투수 기록 순위, 선수별 월별 그래프와 구단별, 상대 선수별 기록을 볼 수 있습니다.
- **전력 보강 현황**: FA, 트레이드, 방출 같은 선수 이동을 구단별로 모아 보여 줍니다.
- **나의 직관**: 다녀온 경기를 체크하면 직관 승률과 다녀온 구장이 쌓입니다. 로그인 없이 쓰고 기록은 휴대폰에만 저장합니다.

| 항목 | 내용 |
| --- | --- |
| 버전 | 3.0.1 (Material 3 기반 새 디자인) |
| 스택 | Flutter 3.47, Dart 3.12, flutter_riverpod 3, go_router 17, dio 5 |
| 구조 | 기능별 폴더 15개(템플릿 포함), 기능마다 `presentation`, `domain`, `data` 세 계층 |
| 테스트 | `flutter test` 481개 (테스트 파일 94개) |
| 배포 | `main` 머지 시 CI와 서명 빌드를 거쳐 fastlane으로 Play 비공개 테스트 트랙에 업로드, 프로덕션 출시는 Play Console에서 직접 |

## 사용자 현황과 마케팅

2026년 12월 28일 기준입니다.

12월 4일부터 이날까지 앱을 쓴 사용자는 19명입니다. 직접 만든 사용 지표에서 설치 하나를 사용자 한 명으로 센 숫자입니다. 개발용 빌드와 에뮬레이터, Google 자동 테스트 기기를 걸러내는 2.3.2 버전부터만 셌습니다.

12월 21일부터는 유튜브 쇼츠로 앱을 알리고 있습니다. 실제 앱 화면을 녹화한 30초 안쪽 영상에 AI 음성을 얹고, 직접 확인한 뒤 게시합니다. 처음에는 앱 사용법을 소개했고, 26일부터는 야구 퀴즈와 선수 기록 비교로 주제를 넓혔습니다. 25일에는 Google Play에 새 스크린샷과 앱 설명도 제출했습니다.

| 기간 | 사용자 | 하루 평균 이용자 |
| --- | --- | --- |
| 쇼츠를 올리기 전, 12월 4일부터 20일까지 (17일) | 6명 | 0.4명 |
| 쇼츠를 올린 뒤, 12월 21일부터 28일까지 (8일) | 14명 | 3.1명 |

한 명은 두 기간에 모두 앱을 써서 합계는 19명입니다. 하루 평균은 그날 앱을 연 사용자 수를 더해 전체 날짜로 나눈 값이고, 전체 25일로는 1.3명입니다. 쇼츠를 올린 뒤 사용자가 늘었지만 12월 20일의 3.0.0 출시와 시기가 겹쳐 모두 쇼츠의 효과로 보기는 어렵습니다. 유입 경로를 나눠 볼 수 있도록 유튜브 채널의 앱 링크는 추적 주소로 바꿔 두었습니다.

## Claude Code로 개발하는 방식

Claude Code로 개발하면서 규칙, 훅, 스킬, 리뷰용 서브에이전트를 만들어 두었습니다. 세 저장소가 같이 쓰는 규칙은 [doo_kbo_harness_kit](https://github.com/shot013/doo_kbo_harness_kit)에서 관리하고, 이 앱은 그 복사본(`.claude/rules/kit-rules.md`)에 앱 규칙만 더해 씁니다.

| 구분 | 위치 | 이 저장소에서 하는 일 |
| --- | --- | --- |
| 규칙 | `CLAUDE.md`, `.claude/rules/*` | 계층 import 방향, 오류 흐름, 색 토큰, PR 전 충돌 확인 |
| 훅 | `.claude/hooks/*` | 생성 파일 수정 차단, 자동 포맷, 브랜치 이름과 커밋 메시지 검사 |
| 스킬 | `.claude/skills/*` | `/add-feature`, `/verify`, `/emulator-qa`(에뮬레이터 시나리오 확인), `/bug-report` |
| 리뷰 서브에이전트 | `.claude/agents/flutter-reviewer.md` | 린터로 잡지 못하는 구조 규칙 검토 |

자세한 내용은 [docs/CLAUDE_CODE.md](docs/CLAUDE_CODE.md)에, 단계별 순서는 [docs/RULE_APPLICATION_ORDER.md](docs/RULE_APPLICATION_ORDER.md)에 있습니다.

## AI 활용 방식

KBO 직관 앱(Flutter 앱, 수집 서버, 관리자 웹)을 혼자 만들면서 AI를 코드 자동완성 도구가 아니라 역할이 나뉜 팀으로 운영했습니다. 기획, 디자인, 리뷰, 개발을 각각 다른 AI 작업자에게 맡기고, 저는 기획안과 디자인 예상도, 운영 배포 세 지점에서만 직접 판단하고 승인했습니다. 이 방식이 흔들리지 않도록 작업 절차와 저장소 규칙, 코드 리뷰 기준을 문서로 만들어 AI가 매번 같은 기준으로 일하게 했고, 문제가 생길 때마다 그 규칙을 고쳐 왔습니다. 그 결과 약 3주 반 동안 PR 226건을 머지하고 앱을 여러 차례 스토어에 출시했으며, 기능 변경은 지라 티켓과 기획 문서로 추적할 수 있습니다.

## 폴더 구조

```
lib/
  main.dart / app.dart   # Firebase, 저장소, 사용 지표 준비, ProviderScope, MaterialApp.router
  core/                  # 라우터, dio 설정, 오류 종류, Result, 테마 색, 공통 위젯
  features/
    home/ main/          # HOME(시즌, 비시즌, 개막 준비), 하단 탭 셸
    game/ game_summary/  # 오늘 경기, 최근 결과, 경기 프리뷰, 경기 요약
    standing/ record/    # 순위, 타자와 투수 기록
    team/ player/        # 팀, 선수 상세
    player_movement/     # 전력 보강 현황 (선수 이동)
    attendance/          # 나의 직관 (휴대폰에만 저장)
    ask_record/          # AI 기록 질문
    favorite_team/       # MY팀
    entry_notice/        # 점검, 강제 업데이트 공지 팝업
    usage_metrics/       # 사용 지표 전송
    example/             # 새 기능을 만들 때 복사하는 템플릿
```

```mermaid
flowchart LR
  subgraph F["features/{기능}/"]
    P["presentation<br/>화면, Riverpod provider"] --> D["domain<br/>entity, usecase,<br/>repository 인터페이스"]
    DA["data<br/>model, datasource,<br/>repository 구현"] -.->|"구현"| D
  end
  DA -- "HTTP / JSON" --> API[("API 서버")]
  DA --> PREFS[("휴대폰 저장소")]
```

기능별로 폴더를 나누고, 기능 안에서 다시 계층을 나눴습니다.

- 기능 하나를 고칠 때 `lib/features/{기능}/` 폴더만 보면 화면부터 API 호출까지 따라갈 수 있고, 기능끼리 파일이 섞이지 않습니다.
- `domain`은 순수 Dart로만 작성해서 Flutter SDK나 `data`, `presentation`을 import하지 않습니다. 그래서 화면이나 네트워크 없이 규칙만 단위 테스트할 수 있고, 서버 API가 나오기 전에도 `data`만 더미로 바꾸면 화면을 먼저 만들 수 있습니다.
- 원본 데이터를 화면 문구로 바꾸는 로직은 위젯 대신 entity의 getter에 모아 두고 여러 화면에서 같이 씁니다.

화면 이동, 데이터 흐름, 빌드 흐름 그림은 [docs/STRUCTURE.md](docs/STRUCTURE.md), 새 기능 추가 절차는 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)에 있습니다.

## 오류 처리

```mermaid
flowchart LR
  DS["datasource<br/>예외를 던짐"] --> RI["repository 구현<br/>Result로 변환"]
  RI -- "Ok(값)" --> PR["provider"]
  RI -- "Err(AppFailure)" --> PR
  PR --> UI["화면<br/>AsyncValue.when<br/>로딩, 오류, 데이터"]
```

- 예외는 data 계층 안에서 처리합니다. datasource는 `ServerException`, `NotFoundException` 같은 예외를 던지고, repository 구현에서만 이를 잡아 `Result<T>`(`Ok` 또는 `Err(AppFailure)`)로 바꿉니다. domain과 화면은 예외를 직접 잡지 않습니다.
- `AppFailure`는 서버 오류, 네트워크 없음, 찾을 수 없음, 캐시, 알 수 없음으로 나눈 sealed class입니다. 요청 전에 연결 상태를 먼저 확인해서, 오프라인이면 바로 네트워크 오류를 돌려줍니다.
- 요청 타임아웃은 연결과 응답 모두 10초이고, 모델이 SQL을 쓰는 기록 질문만 응답을 30초까지 기다립니다. 경기 요약과 나의 직관 화면은 다시 시도해도 결과가 같은 404나 오프라인일 때는 바로 오류를 보여 주고, 서버 오류일 때만 0.5초, 1초 간격으로 두 번까지 다시 시도합니다.
- 서버 데이터를 쓰는 화면은 `AsyncValue.when(data:, loading:, error:)`로 로딩, 오류, 데이터를 나눠서 보여 줍니다.
- 실패한 API 요청과 Flutter 오류는 사용 지표에 담아 서버로 보내고, 관리자 웹의 앱 오류 화면에서 확인합니다. 잡히지 않은 오류는 Firebase Crashlytics에 남습니다. 점검 공지를 확인하는 요청이 실패하더라도 앱을 막지 않고 평소처럼 엽니다.

## 테스트

| 대상 | 테스트 파일 |
| --- | --- |
| domain (entity 가공, usecase) | 23 |
| data (JSON 파싱, repository의 오류 변환) | 27 |
| presentation (provider, 화면 위젯) | 28 |
| 그 밖 (core 유틸과 네트워크, 테마, 공통 위젯, 공지 팝업, 앱 시작) | 16 |

```
flutter test                                  # 전체 (481개)
dart format --output=none --set-exit-if-changed .
flutter analyze                               # 경고 0개
```

GitHub Actions CI는 `develop`에서 `main`으로 가는 릴리스 PR과 `main` push에서 포맷 검사, analyze, 테스트, 릴리스 빌드 확인 순서로 돕니다. `develop`으로 가는 기능 PR은 로컬 검증과 AI 리뷰어(`flutter-reviewer`) 검토를 거쳐 머지합니다. 화면이 바뀌는 변경은 에뮬레이터에서 [시나리오](docs/TEST_SCENARIOS.md)대로 직접 눌러 보고 확인합니다.

## 실행

```
flutter pub get
flutter run                                              # 기본 API 서버로 실행
flutter run --dart-define=BASE_URL=http://<PC-IP>:3651   # 로컬 API 서버로 실행
```

## 문서

| 문서 | 내용 |
| --- | --- |
| [docs/STRUCTURE.md](docs/STRUCTURE.md) | 전체 구성, 화면 구성, 데이터 흐름, 빌드와 배포 |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | 폴더 규칙, 새 기능 추가 절차 |
| [docs/TEST_SCENARIOS.md](docs/TEST_SCENARIOS.md) | 화면별 테스트 시나리오 |
| [docs/DESIGN_TOKENS.md](docs/DESIGN_TOKENS.md) | 색 토큰 |
| [CONTRIBUTING.md](CONTRIBUTING.md) | 브랜치, 커밋, PR 규칙 |
