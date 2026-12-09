/// [word] 뒤에 붙는 조사 `로`/`으로`. 받침이 없거나 ㄹ 받침이면 `로`, 그 밖의
/// 받침이면 `으로`. 한글로 끝나지 않는 말(LG, KIA 같은 영문 팀명)은 읽을 때
/// 모음으로 끝나므로 `로`. 예: LG로, 두산으로, 한화로.
String withRo(String word) {
  if (word.isEmpty) return word;
  final last = word.codeUnitAt(word.length - 1);
  const hangulStart = 0xAC00;
  const hangulEnd = 0xD7A3;
  if (last < hangulStart || last > hangulEnd) return '$word로';
  final batchim = (last - hangulStart) % 28;
  // 0: 받침 없음, 8: ㄹ 받침.
  return batchim == 0 || batchim == 8 ? '$word로' : '$word으로';
}
