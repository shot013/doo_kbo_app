/// 비율 표시 도우미.
library;

/// 앞자리 `0.`을 뗀다. 예: `0.342` → `.342`, `1.000`은 그대로.
String trimLeadingZero(String value) =>
    value.startsWith('0.') ? value.substring(1) : value;
