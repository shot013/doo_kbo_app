import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/theme/app_colors.dart';
import 'package:jikgwan/core/theme/app_theme.dart';
import 'package:jikgwan/core/theme/hero_colors.dart';

void main() {
  test('MY팀이 없거나 모르는 코드면 남보라', () {
    expect(HeroColors.forTeam(null).hero, AppColors.heroDefault);
    expect(HeroColors.forTeam('XX').hero, AppColors.heroDefault);
    expect(HeroColors.forTeam(null).onHero, Colors.white);
  });

  test('구단 색과 강조색을 쓰고 별칭 코드도 받는다', () {
    final lg = HeroColors.forTeam('LG');
    expect(lg.hero, const Color(0xFFC30452));
    expect(lg.accent, const Color(0xFF97003E));
    expect(lg.teamCode, 'LG');
    expect(HeroColors.forTeam('ssg').hero, AppColors.teamHero['SK']);
    expect(HeroColors.forTeam('DOOSAN').teamCode, 'OB');
  });

  test('흰 글자 대비가 4.5보다 낮은 팀(한화)만 진한 글자', () {
    for (final code in AppColors.teamHero.keys) {
      final colors = HeroColors.forTeam(code);
      expect(
        colors.onHero,
        code == 'HH' ? AppColors.textPrimary : Colors.white,
        reason: code,
      );
    }
  });

  test('테마에 위쪽 면 색과 주요 색을 넣는다', () {
    final theme = AppTheme.light('NC');
    expect(theme.extension<HeroColors>()!.teamCode, 'NC');
    expect(theme.colorScheme.primary, AppColors.teamAccent['NC']);
    expect(theme.brightness, Brightness.light);
    expect(theme.scaffoldBackgroundColor, AppColors.background);
  });
}
