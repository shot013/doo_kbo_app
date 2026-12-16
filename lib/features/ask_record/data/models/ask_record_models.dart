import '../../domain/entities/ask_outcome.dart';
import '../../domain/entities/ask_table.dart';

/// `POST /ask-record` 200 응답 (KAN-164 댓글 10116·10118, 서버 README "Ask Record").
/// 결과 entity가 sealed라 상속 대신 변환 함수로 둔다.
abstract final class AskReplyModel {
  static AskReply fromJson(Map<String, dynamic> json) {
    final answerId = json['answerId'] as String;
    final question = json['question'] as String;
    final seasonRange = json['seasonRange'] as String?;
    return switch (json['status'] as String) {
      'ANSWERED' => AskAnswered(
        answerId: answerId,
        question: question,
        seasonRange: seasonRange,
        answer: json['answer'] as String? ?? '',
        basis: json['basis'] as String?,
        table: AskTableModel.fromJson(json),
      ),
      'NO_RECORD' => AskNoRecord(
        answerId: answerId,
        question: question,
        seasonRange: seasonRange,
      ),
      // 모르는 상태가 새로 생겨도 지어낸 답을 보이지 않게 범위 밖으로 본다.
      _ => AskOutOfScope(
        answerId: answerId,
        question: question,
        seasonRange: seasonRange,
      ),
    };
  }
}

abstract final class AskTableModel {
  static AskTable fromJson(Map<String, dynamic> json) {
    final rawColumns = json['columns'] as List<dynamic>? ?? const [];
    final columns = [
      for (final raw in rawColumns.cast<Map<String, dynamic>>())
        AskColumn(
          label: raw['label'] as String,
          type: raw['type'] == 'number'
              ? AskColumnType.number
              : AskColumnType.text,
        ),
    ];
    final rawRows = json['rows'] as List<dynamic>? ?? const [];
    final rows = [
      for (final raw in rawRows.cast<List<dynamic>>())
        [
          for (var i = 0; i < columns.length; i++)
            i < raw.length ? cellText(raw[i]) : AskTable.emptyCell,
        ],
    ];
    return AskTable(
      columns: columns,
      rows: rows,
      hasMore: json['hasMore'] as bool? ?? false,
    );
  }

  /// 서버 값(글자, 숫자, null)을 표시 글자로. 비율 기록은 서버가 ".352" 글자로 준다.
  static String cellText(Object? value) => switch (value) {
    null => AskTable.emptyCell,
    final String text when text.trim().isEmpty => AskTable.emptyCell,
    final String text => text,
    final int number => '$number',
    final num number => '$number',
    _ => '$value',
  };
}

/// `GET /ask-record/suggestions`.
abstract final class AskSuggestionsModel {
  static AskSuggestions fromJson(Map<String, dynamic> json) {
    return AskSuggestions(
      questions: [
        for (final question
            in (json['suggestions'] as List<dynamic>? ?? const []))
          if (question is String && question.trim().isNotEmpty) question,
      ],
      seasonRange: json['seasonRange'] as String?,
    );
  }
}

/// 429 응답의 limit 값.
AskLimitKind? askLimitKindFromJson(Object? value) => switch (value) {
  'INSTALL_DAILY' => AskLimitKind.installDaily,
  'GLOBAL_DAILY' => AskLimitKind.globalDaily,
  'IP_MINUTE' => AskLimitKind.ipMinute,
  _ => null,
};
