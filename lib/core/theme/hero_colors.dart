import 'package:flutter/material.dart';

import 'app_colors.dart';

/// 위쪽 면(hero)과 강조색. MY팀이 있으면 그 팀 색, 없으면 남보라.
/// 팀 하나를 다루는 화면(팀 상세, 선수 상세)은 [TeamTheme]으로 그 팀 색을 쓴다.
@immutable
class HeroColors extends ThemeExtension<HeroColors> {
  const HeroColors({
    required this.hero,
    required this.onHero,
    required this.accent,
    required this.soft,
    required this.onSoft,
    required this.glass,
    this.teamCode,
  });

  /// [teamCode]의 색. 모르는 코드나 null이면 남보라.
  factory HeroColors.forTeam(String? teamCode) {
    final code = normalizeTeamCode(teamCode);
    final hero = AppColors.teamHero[code];
    if (code == null || hero == null) return HeroColors.fallback;
    final onHero = onHeroColor(hero);
    return HeroColors(
      hero: hero,
      onHero: onHero,
      accent: AppColors.teamAccent[code]!,
      soft: AppColors.teamSoft[code]!,
      onSoft: AppColors.teamAccent[code]!,
      glass: _glassFor(onHero),
      teamCode: code,
    );
  }

  static const HeroColors fallback = HeroColors(
    hero: AppColors.heroDefault,
    onHero: Colors.white,
    accent: AppColors.accent,
    soft: AppColors.accentSoft,
    onSoft: AppColors.onAccentSoft,
    glass: _glassOnWhite,
  );

  static const Color _glassOnWhite = Color(0x29FFFFFF); // 흰색 16%
  static const Color _glassOnInk = Color(0x1A1B1B23); // 글자색 10%

  static Color _glassFor(Color onHero) =>
      onHero == Colors.white ? _glassOnWhite : _glassOnInk;

  /// 위쪽 면 바탕.
  final Color hero;

  /// 위쪽 면 위 글자. 흰 글자 대비가 4.5 이상이면 흰색, 아니면 진한 글자(한화).
  final Color onHero;

  /// 버튼, 선택, 승.
  final Color accent;

  /// 선택된 칩·탭의 옅은 바탕과 그 위 글자.
  final Color soft;
  final Color onSoft;

  /// 위쪽 면 위 반투명 버튼 바탕.
  final Color glass;

  /// 이 색의 팀 코드. 남보라면 null.
  final String? teamCode;

  /// 위쪽 면 글자가 흰색인지.
  bool get isLightOnHero => onHero == Colors.white;

  static HeroColors of(BuildContext context) =>
      Theme.of(context).extension<HeroColors>() ?? fallback;

  @override
  HeroColors copyWith({
    Color? hero,
    Color? onHero,
    Color? accent,
    Color? soft,
    Color? onSoft,
    Color? glass,
    String? teamCode,
  }) => HeroColors(
    hero: hero ?? this.hero,
    onHero: onHero ?? this.onHero,
    accent: accent ?? this.accent,
    soft: soft ?? this.soft,
    onSoft: onSoft ?? this.onSoft,
    glass: glass ?? this.glass,
    teamCode: teamCode ?? this.teamCode,
  );

  @override
  HeroColors lerp(covariant HeroColors? other, double t) {
    if (other == null) return this;
    return HeroColors(
      hero: Color.lerp(hero, other.hero, t)!,
      onHero: t < 0.5 ? onHero : other.onHero,
      accent: Color.lerp(accent, other.accent, t)!,
      soft: Color.lerp(soft, other.soft, t)!,
      onSoft: Color.lerp(onSoft, other.onSoft, t)!,
      glass: Color.lerp(glass, other.glass, t)!,
      teamCode: t < 0.5 ? teamCode : other.teamCode,
    );
  }
}

/// WCAG 대비. 흰 글자가 4.5:1 이상이면 흰색, 아니면 진한 글자.
Color onHeroColor(Color hero) {
  final l = hero.computeLuminance();
  final contrast = 1.05 / (l + 0.05);
  return contrast >= 4.5 ? Colors.white : AppColors.textPrimary;
}

const Map<String, String> _teamCodeAliases = {
  'DOOSAN': 'OB',
  'KIA': 'HT',
  'SAMSUNG': 'SS',
  'SSG': 'SK',
  'LOTTE': 'LT',
  'HANWHA': 'HH',
  'KIWOOM': 'WO',
};

/// 서버·자산 맵이 쓰는 팀 코드를 색 표의 코드로 맞춘다. 모르면 null.
String? normalizeTeamCode(String? code) {
  if (code == null) return null;
  final upper = code.toUpperCase();
  final normalized = _teamCodeAliases[upper] ?? upper;
  return AppColors.teamHero.containsKey(normalized) ? normalized : null;
}
