# 디자인 토큰

이 앱은 화면마다 색을 직접 `Color(0xFF...)`로 적지 않고, [`lib/core/theme/app_colors.dart`](../lib/core/theme/app_colors.dart)의
`AppColors`를 통해서만 참조합니다. **코드가 유일한 원본(source of truth)이고, 이 문서는 그
값을 사람이 읽기 쉬운 형태로 옮겨 적은 참고 자료입니다.** `app_colors.dart`를 바꾸면 이
문서도 같이 갱신하세요.

지금 테마는 2.3.0의 "나이트 게임"(KAN-128)입니다. 확정 예상도는 공유 폴더
`figma-sample/theme-redesign-workflow/a-night-game/`(값 표는 `10-tokens.png`)에 있습니다.

## 색의 뜻

색마다 뜻이 정해져 있습니다. 새 화면에서도 같은 뜻으로만 씁니다.

- 초록(`accent`): 승리, 영입, 선택됨, 주요 버튼(화면에 하나)
- 금색(`retain`): 잔류, 점검, 개막 D-day
- 회색(`textMuted`): 패배, 이탈, 보조 정보
- 파랑(`info`): FA 자격, 세이브·홀드, 동점

## 컬러 팔레트

| 토큰 | 값 | 쓰는 곳 |
|---|---|---|
| `background` | `#0A0F1A` | 앱 배경, 시작 화면 배경(`splash_colors.xml`, iOS LaunchScreen과 같은 값) |
| `surface` | `#172033` | 카드, 바텀시트, 다이얼로그 |
| `surfaceHigh` | `#212C42` | 오늘의 경기 카드, 카드 안 칸, 하단 탭 바, 스낵바, 보조 버튼 |
| `border` | `#2E3B55` | 구분선, 이닝 배지, 등번호 원, 테두리형 버튼 |
| `line` | `#FFFFFF` 7% | 카드·칩의 옅은 1px 테두리 |
| `textPrimary` | `#F2F4F7` | 기본 글자·아이콘, 로딩 표시 |
| `textMuted` | `#8B95A7` | 보조 글자, 비활성, 패배·이탈 |
| `textMutedOnTint` | `#9AA3B4` | 회색 배지(이탈, 방출 등) 안 글자 |
| `accent` | `#34D399` | 위 "색의 뜻" 참고 |
| `onAccent` | `#04140C` | `accent` 위 글자 |
| `retain` | `#F5B83D` | 위 "색의 뜻" 참고 |
| `info` | `#60A5FA` | 위 "색의 뜻" 참고 |
| `navActive` / `onNavActive` | `#F2F4F7` / `#0A0F1A` | 하단 탭의 지금 탭 흰 알약과 그 위 글자. 다른 곳에는 쓰지 않음 |
| `chartOpponent` | `#6B7890` | 득점 흐름 그래프의 진 팀 막대 |
| `brand` | `#F5B83D` | 앱 로고 "직관" 뒤 금색 점 |
| `shadow` | `#000000` 40% | 하단 탭 바 그림자 |
| `accentSoft` / `retainSoft` / `infoSoft` / `mutedSoft` | 각 색 14% / 14% / 12% / 16% | 배지 바탕, 선택된 행, 아이콘 칸 |

`retain`과 `brand`는 지금 같은 값이지만 뜻이 달라 나눠 둡니다. 로고 색만 바꿀 때 잔류 배지가 함께 바뀌지 않게 하기 위해서입니다.

## 글꼴과 모양

| 항목 | 값 |
|---|---|
| 글꼴 | Pretendard(`assets/fonts`, 400·500·600·700·800, OFL-1.1). `AppTheme.fontFamily`로 앱 전체 기본 글꼴. 용량을 줄이려고 Pretendard 공식 서브셋 글자 목록(한글 2,780자 + 라틴·기호, 패키지의 `subset_glyphs.txt`)으로 줄였다(굵기당 약 0.55MB). 목록에 없는 드문 한글은 기기 기본 글꼴로 보인다 |
| 카드 | 모서리 16, `line` 테두리, 안쪽 여백 16 (`AppCard`) |
| 카드 안 칸 | 모서리 12~14 |
| 전체 너비 버튼 | 모서리 14, 높이 48 |
| 칩 | 모서리 18(알약), 비활성은 `line` 테두리 |
| 상태 배지 | 모서리 6, 바탕은 `*Soft` |
| 아이콘 칸 | 모서리 12 사각 |
| 하단 탭 | 다섯 탭 모두 아이콘 + 이름(11·600, 지금 탭은 700), 지금 탭은 흰 알약(62×52, 모서리 24) |
| 큰 점수 | 26·800, 가운데 쌍점은 `textMuted` (`ScoreText`) |

## AppTheme과의 관계

[`lib/core/theme/app_theme.dart`](../lib/core/theme/app_theme.dart)는 `AppColors`로 Material 3
`ColorScheme`과 앱바·다이얼로그·바텀시트·스낵바·로딩 표시 기본값을 정합니다(다크 테마 하나만
사용, [`app.dart`](../lib/app.dart)에서 `ThemeMode.dark`로 고정). `surfaceTintColor: Colors.transparent`를
빼면 Material 3 기본 틴트가 스크롤 시 앱바와 시트에 덧씌워집니다.

## 새 색이 필요할 때

1. 정말 새로운 역할인지 먼저 확인합니다. 대부분 위 토큰 중 하나로 표현됩니다.
2. `app_colors.dart`에 값이 아니라 용도로 이름 지은 상수를 추가합니다(`skyBlue`가 아니라 `navActive`).
3. 이 문서의 표에 한 줄 추가합니다.
