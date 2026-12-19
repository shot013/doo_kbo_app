import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'hero_colors.dart';

/// 모서리 값 (Material 3 키트 0/4/8/12/16/20/28/32).
abstract final class AppRadius {
  /// 배지, 승패 칸.
  static const double badge = 8;

  /// 칩, 묶음 버튼.
  static const double chip = 12;

  /// 버튼, 입력칸.
  static const double button = 16;

  /// 카드.
  static const double card = 20;

  /// 시트, 팝업.
  static const double sheet = 28;

  /// 위쪽 면 아래 모서리.
  static const double hero = 32;
}

/// 글자 크기 (Pretendard, 숫자까지 고정폭). 10-tokens.png "글자 크기".
abstract final class AppText {
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  /// 큰 숫자 52/900 (.312).
  static const TextStyle bigNumber = TextStyle(
    fontSize: 52,
    fontWeight: FontWeight.w900,
    height: 1.1,
    fontFeatures: tabular,
  );

  /// 선수 이름 30/900.
  static const TextStyle playerName = TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w900,
    height: 1.2,
  );

  /// 화면 제목 24/800.
  static const TextStyle screenTitle = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w800,
    height: 1.25,
  );

  /// 상단 바 20/700.
  static const TextStyle topBar = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.3,
  );

  /// 묶음 제목 18/700.
  static const TextStyle sectionTitle = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 1.3,
  );

  /// 카드 제목 17/700.
  static const TextStyle cardTitle = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    height: 1.35,
  );

  /// 본문 16/400.
  static const TextStyle body = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );

  /// 목록 15/600.
  static const TextStyle list = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );

  /// 보조 13/400.
  static const TextStyle caption = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.4,
  );

  /// 표 머리 12/400.
  static const TextStyle tableHead = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.35,
  );
}

abstract final class AppTheme {
  /// 앱에 포함한 글꼴 (assets/fonts, OFL-1.1).
  static const String fontFamily = 'Pretendard';

  /// 밝은 쿨톤 테마 하나만 쓴다(A1, 다크 모드 없음). 위쪽 면과 강조색은
  /// [teamCode]의 색, null이면 남보라.
  static ThemeData light([String? teamCode]) =>
      fromHero(HeroColors.forTeam(teamCode));

  static ThemeData fromHero(HeroColors hero) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: fontFamily,
    );
    // 숫자는 어디서나 고정폭(tnum). Material이 기본 글자 모양으로 bodyMedium을
    // 내려 주므로 TextStyle을 직접 쓰는 위젯도 이 설정을 물려받는다.
    TextStyle? tab(TextStyle? s) => s?.copyWith(
      fontFeatures: AppText.tabular,
      color: AppColors.textPrimary,
    );
    final t = base.textTheme;
    final textTheme = t.copyWith(
      displayLarge: tab(t.displayLarge),
      displayMedium: tab(t.displayMedium),
      displaySmall: tab(t.displaySmall),
      headlineLarge: tab(t.headlineLarge),
      headlineMedium: tab(t.headlineMedium),
      headlineSmall: tab(t.headlineSmall),
      titleLarge: tab(t.titleLarge),
      titleMedium: tab(t.titleMedium),
      titleSmall: tab(t.titleSmall),
      bodyLarge: tab(t.bodyLarge),
      bodyMedium: tab(t.bodyMedium),
      bodySmall: tab(t.bodySmall),
      labelLarge: tab(t.labelLarge),
      labelMedium: tab(t.labelMedium),
      labelSmall: tab(t.labelSmall),
    );
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.button),
    );
    const buttonText = TextStyle(
      fontFamily: fontFamily,
      fontSize: 15,
      fontWeight: FontWeight.w700,
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      textTheme: textTheme,
      extensions: [hero],
      colorScheme: ColorScheme.light(
        surface: AppColors.background,
        onSurface: AppColors.textPrimary,
        onSurfaceVariant: AppColors.textMuted,
        primary: hero.accent,
        onPrimary: Colors.white,
        primaryContainer: hero.hero,
        onPrimaryContainer: hero.onHero,
        secondaryContainer: hero.soft,
        onSecondaryContainer: hero.onSoft,
        surfaceContainerLowest: AppColors.surface,
        surfaceContainerLow: AppColors.surface,
        surfaceContainer: AppColors.surface,
        surfaceContainerHigh: AppColors.surface,
        surfaceContainerHighest: AppColors.surfaceHigh,
        outline: AppColors.line,
        outlineVariant: AppColors.line,
        inverseSurface: AppColors.inverse,
        onInverseSurface: AppColors.onInverse,
        inversePrimary: AppColors.inverseAccent,
        scrim: AppColors.scrim,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: hero.hero,
        foregroundColor: hero.onHero,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        systemOverlayStyle: hero.isLightOnHero
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        titleTextStyle: AppText.topBar.copyWith(
          fontFamily: fontFamily,
          color: hero.onHero,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        barrierColor: AppColors.scrim,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sheet),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: AppColors.scrim,
        showDragHandle: false,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.inverse,
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: AppColors.onInverse,
          fontSize: 14,
        ),
        actionTextColor: AppColors.inverseAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: hero.accent,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 48),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: hero.accent,
          minimumSize: const Size(64, 48),
          side: BorderSide(color: hero.accent, width: 1.5),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: hero.accent,
          textStyle: buttonText,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: hero.accent),
      dividerTheme: const DividerThemeData(
        color: AppColors.line,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        hintStyle: const TextStyle(color: AppColors.textFaint),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

/// 글자 크기 설정을 키운 기기인지 (1.15배 넘게). 이때는 줄 바꿈 대신 줄 구성을
/// 바꾼다 (리뷰 2차 N1·N2, 예상도 full/11).
bool isLargeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) > 11.5;

/// 팀 하나를 다루는 화면(팀 상세, 선수 상세)과 경기 화면에서 그 팀 색을 쓴다.
/// [teamCode]가 null이거나 모르는 코드면 남보라.
class TeamTheme extends StatelessWidget {
  const TeamTheme({required this.teamCode, required this.child, super.key});

  final String? teamCode;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Theme(data: AppTheme.light(teamCode), child: child);
  }
}
