# 디자인 토큰

이 앱은 화면마다 색을 직접 `Color(0xFF...)`로 적지 않고, [`lib/core/theme/app_colors.dart`](../lib/core/theme/app_colors.dart)의
`AppColors`와 위쪽 면 색 [`HeroColors`](../lib/core/theme/hero_colors.dart)를 통해서만 참조합니다.
**코드가 유일한 원본(source of truth)이고, 이 문서는 그 값을 사람이 읽기 쉬운 형태로 옮겨 적은
참고 자료입니다.** 색 파일을 바꾸면 이 문서도 같이 갱신하세요.

지금 테마는 3.0.0의 "Material 3 쿨톤"(KAN-179)입니다. 확정 예상도는 공유 폴더
`figma-sample/app-redesign-m3/full/`(값 표는 `10-tokens.png`, 수정안은 `changes.md`)에 있습니다.
2.3.0의 어두운 "나이트 게임" 테마는 없앴고 다크 모드는 두지 않습니다(A1).

## 색 규칙

- 바탕·카드·글자는 쿨톤으로 고정합니다.
- 위쪽 면(앱바와 그 아래로 이어지는 면)과 강조색만 MY팀 색으로 바뀝니다. MY팀이 없으면 남보라.
  `App`이 MY팀으로 `AppTheme.light(teamCode)`를 만들고, 위젯은 `HeroColors.of(context)`로 읽습니다.
- 팀 하나를 다루는 화면(팀 상세, 선수 상세)은 `TeamTheme(teamCode: ...)`로 그 팀 색을 씁니다.
- 위쪽 면 글자는 흰 글자 대비가 4.5 이상이면 흰색, 아니면 진한 글자(`onHeroColor`, 지금은 한화만).
  반투명 글자는 쓰지 않습니다.

## 고정 색 (`AppColors`)

| 토큰 | 값 | 쓰는 곳 |
|---|---|---|
| `background` | `#F3F3FA` | 앱 바탕, 시작 화면 바탕(`splash_colors.xml`, iOS LaunchScreen과 같은 값) |
| `surface` | `#FFFFFF` | 카드, 시트, 팝업, 아래 탭 바 |
| `surfaceHigh` | `#ECECF3` | 카드 안 회색 칸, 보조 버튼 |
| `track` | `#E8E8F3` | 묶음 버튼 바탕 |
| `line` | `#E6E6F0` | 구분선, 칩 테두리 |
| `skeleton` | `#E6E6F0` | 불러오는 중 자리 |
| `textPrimary` | `#1B1B23` | 기본 글자 |
| `textMuted` | `#6E6E86` | 보조 글자, 진 팀 점수 |
| `textFaint` | `#A3A3B8` | 흐린 글자, 화살표, 패 칸 테두리 |
| `green` / `greenSoft` | `#1B7F47` / `#E2F3E8` | 남음(잔류·재계약) |
| `amber` / `amberSoft` | `#946200` / `#FBF0D8` | 나감(이적) |
| `blue` / `blueSoft` | `#2F55C4` / `#E3E9FB` | 들어옴(영입·트레이드) |
| `gray` / `graySoft` | `#5F5F75` / `#ECECF3` | 그 밖(은퇴·방출·입대·전체 보기), 무 |
| `live` | `#1FB866` | 진행 중 경기 점 |
| `inverse` / `onInverse` / `inverseAccent` | `#2E2E3A` / `#F2F1FA` / `#C2C0FF` | 알림 바(스낵바)와 그 버튼 |
| `shadow` | `#34328C` 8% | 카드 그림자 (0 6 20) |
| `segmentShadow` | `#34328C` 10% | 묶음 버튼의 고른 칸 그림자 (0 2 6) |
| `navShadow` | `#34328C` 6% | 아래 탭 바 그림자 (0 -4 16) |
| `scrim` | `#1B1B23` 40% | 팝업·시트 뒤 막 |
| `brand` | `#FFC94A` | 앱 로고 "직관." 점 (흰 글자 위쪽 면에서만) |
| `heroDefault` / `accent` / `accentSoft` / `onAccentSoft` | `#5B57E8` / `#413BCF` / `#E9E8FF` / `#3A36B8` | MY팀이 없을 때 위쪽 면·강조·옅은 강조 |

개편 중에 남겨 두었던 이전 이름(`retain`, `info`, `mutedSoft`, `textMutedOnTint`, `chartOpponent`, `border`)은 3.0.0에서 지웠습니다.

## MY팀 색 (`HeroColors`)

| 역할 | 뜻 |
|---|---|
| `hero` / `onHero` | 위쪽 면 바탕과 그 위 글자 |
| `accent` | 주요 버튼, 선택, 승 |
| `soft` / `onSoft` | 고른 칩·탭의 옅은 바탕과 글자 |
| `glass` | 위쪽 면 위 반투명 버튼 (흰 글자 면은 흰색 16%, 진한 글자 면은 글자색 10%) |

10개 구단 값(`AppColors.teamHero` / `teamAccent` / `teamSoft`)은 Material Color Utilities로 구단 색에서 계산했습니다.

| 구단 | 위쪽 면 | 강조 | 위쪽 면 글자 |
|---|---|---|---|
| LG | `#C30452` | `#97003E` | 흰색 |
| 두산 | `#1A1748` | `#020024` | 흰색 |
| KIA | `#EA0029` | `#BB001F` | 흰색 |
| 삼성 | `#074CA1` | `#003678` | 흰색 |
| 롯데 | `#041E42` | `#000616` | 흰색 |
| 한화 | `#FF6600` | `#A33E00` | 진한 글자 |
| SSG | `#CE0E2D` | `#A3001F` | 흰색 |
| NC | `#315288` | `#153B6F` | 흰색 |
| KT | `#231F20` | `#0A0708` | 흰색 (빨강 세 팀과 겹쳐 검정) |
| 키움 | `#820024` | `#590016` | 흰색 |

## 글자 (`AppText`, Pretendard, 숫자는 어디서나 고정폭)

| 이름 | 크기/굵기 | 예 |
|---|---|---|
| `bigNumber` | 52/900 | 선수 상세 .312 |
| `playerName` | 30/900 | 선수 이름 |
| `screenTitle` | 24/800 | 위쪽 면 화면 제목 |
| `topBar` | 20/700 | 뒤로 가기 상단 바 |
| `sectionTitle` | 18/700 | 묶음 제목 |
| `cardTitle` | 17/700 | 카드 제목 |
| `body` | 16/400 | 본문 |
| `list` | 15/600 | 목록 |
| `caption` | 13/400 | 보조 |
| `tableHead` | 12/400 | 표 머리 |

글꼴 파일은 `assets/fonts`(400·500·600·700·800, OFL-1.1)이고, Pretendard 공식 서브셋 글자 목록(한글 2,780자 +
라틴·기호)으로 줄였습니다. 900 굵기 파일은 없어 800으로 보입니다. 숫자 고정폭은 테마의 모든 글자 모양에
`FontFeature.tabularFigures()`를 넣어 처리합니다.

## 모양 (`AppRadius`)

| 항목 | 값 |
|---|---|
| 위쪽 면 아래 모서리 | 32 (`HeroPanel`) |
| 시트·팝업 | 28 |
| 카드 | 20, 흰 바탕, 그림자, 테두리 없음 (`AppCard`) |
| 버튼·입력칸 | 16, 높이 48 |
| 칩·묶음 버튼 | 12, 칩 높이 34 (`ToggleChip`), 묶음 버튼 높이 44 (`SegmentedTabs`) |
| 배지·승패 칸 | 8 (`StatusBadge`, `RecentFormBadge`) |
| 간격 | 4·8·12·16·20·24, 화면 좌우 16, 카드 안 16~18, 누르는 곳 최소 48 |
| 아래 탭 | 높이 80, 다섯 이름 늘 보임, 지금 탭은 옅은 강조색 알약(56×32) |

## AppTheme과의 관계

[`lib/core/theme/app_theme.dart`](../lib/core/theme/app_theme.dart)의 `AppTheme.light(teamCode)`는 MY팀 색으로
Material 3 `ColorScheme`과 앱바·버튼·다이얼로그·시트·스낵바·입력칸 기본값을 정하고 `HeroColors`를 테마 확장으로 넣습니다.
`surfaceTintColor: Colors.transparent`를 빼면 Material 3 기본 틴트가 스크롤 시 앱바와 시트에 덧씌워집니다.

## 새 색이 필요할 때

1. 정말 새로운 역할인지 먼저 확인합니다. 대부분 위 토큰 중 하나로 표현됩니다.
2. `app_colors.dart`에 값이 아니라 용도로 이름 지은 상수를 추가합니다.
3. 이 문서의 표에 한 줄 추가합니다.
