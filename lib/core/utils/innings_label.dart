/// 이닝 표시 도우미.
library;

final _kboDecimal = RegExp(r'^(\d+)(?:\.(\d))?$');
final _mixedFraction = RegExp(r'^(?:(\d+)\s+)?([12])/3$');

/// KBO 이닝 표기를 분수로 바꾼다. `56.1` → `56⅓`, `9.2` → `9²⁄₃`, `166.0` → `166`,
/// `0.1` → `⅓`. `56 1/3`처럼 이미 분수로 온 값도 같은 모양으로 맞춘다.
/// `56.1`은 56과 10분의 1로 읽힐 수 있어 화면에는 분수만 쓴다(KAN-177).
/// 알 수 없는 형식(`-` 등)은 그대로 돌려준다.
String formatInnings(String raw) => _convert(raw, _shownFraction);

/// 화면 읽기 프로그램용. `56.1` → `56과 3분의 1`, `0.2` → `3분의 2`.
String spokenInnings(String raw) => _convert(raw, _spokenFraction);

/// 앱 글꼴 Pretendard에는 ⅓(U+2153)만 있고 ⅔(U+2154)가 없어 기기 글꼴로 대신
/// 그려지므로, ⅔는 Pretendard에 있는 위첨자 2 + 분수 사선 + 아래첨자 3으로 짜 맞춘다(⅓과 같은 모양).
String _shownFraction(int whole, int thirds) {
  final fraction = thirds == 1 ? '⅓' : '²⁄₃';
  return whole == 0 ? fraction : '$whole$fraction';
}

String _spokenFraction(int whole, int thirds) {
  final fraction = '3분의 $thirds';
  return whole == 0 ? fraction : '$whole과 $fraction';
}

String _convert(String raw, String Function(int whole, int thirds) join) {
  final value = raw.trim();
  final decimal = _kboDecimal.firstMatch(value);
  if (decimal != null) {
    final thirds = switch (decimal.group(2)) {
      null || '0' => 0,
      '1' => 1,
      '2' => 2,
      _ => null,
    };
    if (thirds == null) return raw;
    return _join(int.parse(decimal.group(1)!), thirds, join);
  }
  final mixed = _mixedFraction.firstMatch(value);
  if (mixed != null) {
    return _join(
      int.parse(mixed.group(1) ?? '0'),
      int.parse(mixed.group(2)!),
      join,
    );
  }
  return raw;
}

String _join(
  int whole,
  int thirds,
  String Function(int whole, int thirds) join,
) => thirds == 0 ? '$whole' : join(whole, thirds);
