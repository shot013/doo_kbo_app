# 직관 (JIKGWAN)

> 전체 구조(앱 · 서버 · 관리자 웹 · 수집 · 배포): [서버 README의 전체 구조](https://github.com/shot013/doo_kbo_scraping_server#전체-구조)

KBO 경기 일정·결과, 순위, 선수 기록과 내가 다녀온 경기(직관) 기록을 한 곳에서 보는 Android 앱입니다. Google Play에 출시해 운영하고 있습니다.

[Google Play에서 보기](https://play.google.com/store/apps/details?id=com.kbo.app) · [API 서버 저장소](https://github.com/shot013/doo_kbo_scraping_server) · [관리자 웹 저장소](https://github.com/shot013/doo_kbo_admin)

<!-- 스크린샷을 넣을 때: docs/images/에 파일을 두고 아래 칸의 글자를 <img src="docs/images/파일명.png" width="200" alt="화면 이름" />로 바꾼다. -->
<table>
  <tr>
    <td align="center" width="25%">(스크린샷 자리)<br />HOME</td>
    <td align="center" width="25%">(스크린샷 자리)<br />나의 직관</td>
    <td align="center" width="25%">(스크린샷 자리)<br />기록</td>
    <td align="center" width="25%">(스크린샷 자리)<br />선수 상세</td>
  </tr>
  <tr>
    <td align="center"><b>HOME</b><br />오늘의 경기 · 최근 결과<br />비시즌에는 개막 카운트다운 · 전력 보강 현황</td>
    <td align="center"><b>나의 직관</b><br />다녀온 경기 체크 · 목록</td>
    <td align="center"><b>기록</b><br />타자 · 투수 기록 순위</td>
    <td align="center"><b>선수 상세</b><br />시즌 기록 · 구단별 · 상대 투수·타자별 기록</td>
  </tr>
</table>

| 항목 | 내용 |
| --- | --- |
| 버전 | Google Play 2.3.0 (`main`) |
| 스택 | Flutter 3.47, Dart 3.12, flutter_riverpod 3, go_router 17, dio 5 |
| 구조 | 기능별 폴더 14개(템플릿 포함), 기능마다 `presentation` / `domain` / `data` 3계층 |
| 테스트 | `flutter test` 270개 (테스트 파일 63개) |
| 배포 | `main` 머지 → CI → 서명 빌드 → fastlane으로 Play 비공개 테스트 트랙 업로드 → Play Console에서 프로덕션 출시 |

## 폴더 구조

```
lib/
  main.dart / app.dart   # Firebase · 저장소 · 사용 지표 준비, ProviderScope, MaterialApp.router
  core/                  # 라우터, dio 설정, 오류 종류, Result, 테마 색, 공통 위젯
  features/
    home/ main/          # HOME(시즌 · 비시즌), 하단 탭 셸
    game/ game_summary/  # 오늘 경기, 최근 결과, 경기 프리뷰, 경기 요약
    standing/ record/    # 순위, 타자 · 투수 기록
    team/ player/        # 팀 · 선수 상세
    player_movement/     # 전력 보강 현황 (선수 이동)
    attendance/          # 나의 직관 (휴대폰에만 저장)
    favorite_team/       # MY팀
    entry_notice/        # 점검 · 강제 업데이트 공지 팝업
    usage_metrics/       # 사용 지표 전송
    example/             # 새 기능을 만들 때 복사하는 템플릿
```

```mermaid
flowchart LR
  subgraph F["features/{기능}/"]
    P["presentation<br/>화면 · Riverpod provider"] --> D["domain<br/>entity · repository 인터페이스 · usecase"]
    DA["data<br/>model · datasource · repository 구현"] -.->|"구현"| D
  end
  DA -- "HTTP / JSON" --> API[("API 서버")]
  DA --> PREFS[("휴대폰 저장소")]
```

이렇게 나눈 이유:

- **기능별 폴더**: 기능 하나를 고칠 때 `lib/features/{기능}/`만 보면 화면부터 API 호출까지 따라갈 수 있습니다. 기능끼리 파일이 섞이지 않습니다.
- **domain은 순수 Dart**: `domain`은 Flutter SDK, `data`, `presentation`을 import하지 않습니다. 화면이나 네트워크 없이 규칙만 단위 테스트할 수 있고, 서버 API가 나오기 전에는 `data`만 더미로 바꿔 화면을 먼저 만들 수 있습니다.
- **표시용 가공은 entity getter에**: 원본 데이터를 화면 문구로 바꾸는 로직을 위젯에 두지 않고 entity에 모아 여러 화면이 같이 씁니다.

화면 이동, 데이터 흐름, 빌드 흐름 그림은 [docs/STRUCTURE.md](docs/STRUCTURE.md), 새 기능 추가 절차는 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)에 있습니다.

## 오류 처리

```mermaid
flowchart LR
  DS["datasource<br/>예외를 던짐"] --> RI["repository 구현<br/>Result로 변환"]
  RI -- "Ok(값)" --> PR["provider"]
  RI -- "Err(AppFailure)" --> PR
  PR --> UI["화면<br/>AsyncValue.when<br/>로딩 · 오류 · 데이터"]
```

- **예외는 data 계층 안에서 끝냅니다.** datasource는 `ServerException`, `NotFoundException` 같은 예외를 던지고, repository 구현만 이를 잡아 `Result<T>`(`Ok` / `Err(AppFailure)`)로 바꿉니다. domain과 화면은 예외를 직접 잡지 않습니다.
- **오류 종류를 나눕니다.** `AppFailure`는 서버 오류, 네트워크 없음, 찾을 수 없음, 캐시, 알 수 없음으로 나뉘는 sealed class입니다. 요청 전에 연결 상태를 먼저 확인해 오프라인이면 바로 네트워크 오류를 돌려줍니다.
- **재시도와 타임아웃을 정해 둡니다.** 요청 타임아웃은 연결·응답 각 10초입니다. 경기 요약과 나의 직관 화면은 다시 해도 결과가 같은 404와 오프라인이면 재시도 없이 바로 오류를 보이고, 서버 오류만 0.5초, 1초 간격으로 두 번까지 다시 시도합니다.
- **화면은 같은 방식으로 상태를 보입니다.** 서버 데이터를 쓰는 화면은 `AsyncValue.when(data:, loading:, error:)`로 로딩·오류·데이터를 나눕니다.
- **오류를 수집합니다.** 실패한 API 요청과 Flutter 오류는 사용 지표로 서버에 보내 관리자 웹의 앱 오류 화면에서 보고, 잡히지 않은 오류는 Firebase Crashlytics에 남깁니다. 점검 공지를 확인하는 요청이 실패하면 앱을 막지 않고 평소대로 엽니다.

## 테스트

| 대상 | 테스트 파일 |
| --- | --- |
| domain (entity 가공, usecase) | 9 |
| data (JSON 파싱, repository의 오류 변환) | 24 |
| presentation (provider, 화면 위젯) | 21 |
| 그 밖 (core 유틸·네트워크, 공통 위젯, 공지 팝업, 앱 시작) | 9 |

```
flutter test                                  # 전체 (270개)
dart format --output=none --set-exit-if-changed .
flutter analyze                               # 경고 0개
```

GitHub Actions CI는 `develop` → `main` 릴리스 PR과 `main` push에서 포맷 → analyze → 테스트 → 릴리스 빌드 확인 순으로 돕니다. `develop`으로 가는 기능 PR은 로컬 검증과 AI 리뷰어(`flutter-reviewer`) 검토를 거쳐 머지합니다. 화면이 바뀐 변경은 에뮬레이터에서 [시나리오](docs/TEST_SCENARIOS.md)대로 직접 눌러 확인합니다.

## 실행

```
flutter pub get
flutter run                                              # 기본 API 서버로 실행
flutter run --dart-define=BASE_URL=http://<PC-IP>:3651   # 로컬 API 서버로 실행
```

## Claude Code로 개발하는 방식

규칙, 훅, 스킬, 리뷰 서브에이전트를 두고 Claude Code로 개발합니다. 세 저장소가 공유하는 규칙은 [doo_kbo_harness_kit](https://github.com/shot013/doo_kbo_harness_kit)에 있고, 이 앱은 그 복사본(`.claude/rules/kit-rules.md`) 위에 앱 규칙만 얹습니다.

| 층 | 위치 | 이 저장소에서 하는 일 |
| --- | --- | --- |
| 규칙 | `CLAUDE.md`, `.claude/rules/*` | 계층 import 방향, 오류 흐름, 색 토큰, PR 전 충돌 확인 |
| 훅 | `.claude/hooks/*` | 생성 파일 수정 차단, 자동 포맷, 브랜치명·커밋 메시지 검사 |
| 스킬 | `.claude/skills/*` | `/add-feature`, `/verify`, `/emulator-qa`(에뮬레이터 시나리오 확인), `/bug-report` |
| 서브에이전트 | `.claude/agents/flutter-reviewer.md` | 린터가 못 잡는 구조 규칙 리뷰 |

자세한 내용은 [docs/CLAUDE_CODE.md](docs/CLAUDE_CODE.md), 단계별 순서는 [docs/RULE_APPLICATION_ORDER.md](docs/RULE_APPLICATION_ORDER.md).

## 문서

- [docs/STRUCTURE.md](docs/STRUCTURE.md): 전체 구성, 화면 구성, 데이터 흐름, 빌드와 배포
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): 폴더 규칙, 새 기능 추가 절차
- [docs/TEST_SCENARIOS.md](docs/TEST_SCENARIOS.md): 화면별 테스트 시나리오
- [docs/DESIGN_TOKENS.md](docs/DESIGN_TOKENS.md): 색 토큰
- [CONTRIBUTING.md](CONTRIBUTING.md): 브랜치, 커밋, PR 규칙
