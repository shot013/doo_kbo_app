import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/error/exceptions.dart';
import 'package:jikgwan/features/ask_record/data/datasources/ask_record_remote_data_source.dart';
import 'package:jikgwan/features/ask_record/data/models/ask_record_models.dart';
import 'package:jikgwan/features/ask_record/domain/entities/ask_outcome.dart';
import 'package:jikgwan/features/ask_record/domain/entities/ask_table.dart';

import '../../../support/fake_http_client_adapter.dart';

const _installId = '9b2f0c7e-3d1a-4c5b-8e6f-0a1b2c3d4e5f';

Map<String, Object?> _answered() => {
  'status': 'ANSWERED',
  'answerId': 'a1',
  'question': '올해 홈런 1위는 누구야?',
  'answer': '2026 정규시즌 기준으로 찾은 기록이에요. 표를 확인해 주세요.',
  'basis': '2026 정규시즌 기준',
  'columns': [
    {'label': '선수', 'type': 'text'},
    {'label': '팀', 'type': 'text'},
    {'label': '타율', 'type': 'number'},
    {'label': '홈런', 'type': 'number'},
  ],
  'rows': [
    ['디아즈', '삼성', '.314', 44],
    ['데이비슨', 'NC', null, 36],
  ],
  'hasMore': true,
  'seasonRange': '2026 시즌',
};

(AskRecordRemoteDataSourceImpl, FakeHttpClientAdapter) _source(
  FakeHttpClientAdapter adapter,
) {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
    ..httpClientAdapter = adapter;
  return (AskRecordRemoteDataSourceImpl(dio), adapter);
}

FakeHttpClientAdapter _json(Object body, int status) =>
    FakeHttpClientAdapter.response(
      jsonEncode(body),
      statusCode: status,
      contentType: Headers.jsonContentType,
    );

void main() {
  group('ask', () {
    test('parses an answer and sends the install id and question', () async {
      final (source, adapter) = _source(
        FakeHttpClientAdapter.success(_answered()),
      );

      final reply = await source.ask(installId: _installId, question: '홈런 1위');

      expect(adapter.lastRequest?.path, '/ask-record');
      expect(adapter.lastRequest?.data, {
        'installId': _installId,
        'question': '홈런 1위',
      });
      expect(
        adapter.lastRequest?.receiveTimeout,
        AskRecordRemoteDataSourceImpl.answerTimeout,
      );
      final answered = reply as AskAnswered;
      expect(answered.basis, '2026 정규시즌 기준');
      expect(answered.seasonRange, '2026 시즌');
      expect(answered.table.hasMore, isTrue);
      expect(answered.table.columns.map((c) => c.type), [
        AskColumnType.text,
        AskColumnType.text,
        AskColumnType.number,
        AskColumnType.number,
      ]);
      expect(answered.table.rows, [
        ['디아즈', '삼성', '.314', '44'],
        ['데이비슨', 'NC', AskTable.emptyCell, '36'],
      ]);
    });

    test('maps NO_RECORD and OUT_OF_SCOPE without a table', () async {
      for (final (status, type) in [
        ('NO_RECORD', AskNoRecord),
        ('OUT_OF_SCOPE', AskOutOfScope),
        ('SOMETHING_NEW', AskOutOfScope),
      ]) {
        final (source, _) = _source(
          FakeHttpClientAdapter.success({
            'status': status,
            'answerId': 'a2',
            'question': '올해 우승은?',
            'answer': null,
            'basis': null,
            'columns': null,
            'rows': null,
            'hasMore': false,
            'seasonRange': '2026 시즌',
          }),
        );
        final reply = await source.ask(installId: _installId, question: 'q');
        expect(reply.runtimeType, type, reason: status);
        expect(reply.seasonRange, '2026 시즌');
      }
    });

    test('turns 429 into AskLimitedException with the wait time', () async {
      final (source, _) = _source(
        _json({
          'status': 'LIMITED',
          'limit': 'IP_MINUTE',
          'retryAfterSeconds': 38,
        }, 429),
      );

      await expectLater(
        source.ask(installId: _installId, question: 'q'),
        throwsA(
          isA<AskLimitedException>()
              .having((e) => e.kind, 'kind', AskLimitKind.ipMinute)
              .having((e) => e.retryAfterSeconds, 'seconds', 38),
        ),
      );
    });

    test('503 (model unavailable) is a server error', () async {
      final (source, _) = _source(_json({'status': 'ERROR'}, 503));
      await expectLater(
        source.ask(installId: _installId, question: 'q'),
        throwsA(isA<ServerException>()),
      );
    });

    test('a CloudFront HTML page is a server error', () async {
      final (source, _) = _source(
        FakeHttpClientAdapter.response('<html>502</html>', statusCode: 502),
      );
      await expectLater(
        source.ask(installId: _installId, question: 'q'),
        throwsA(isA<ServerException>()),
      );
    });
  });

  group('suggestions', () {
    test('parses questions and the season range', () async {
      final (source, _) = _source(
        FakeHttpClientAdapter.success({
          'suggestions': ['올해 홈런 1위는 누구야?', ' ', '정규시즌 순위 알려줘'],
          'seasonRange': '2025~2026 시즌',
        }),
      );
      final suggestions = await source.getSuggestions();
      expect(suggestions.questions, ['올해 홈런 1위는 누구야?', '정규시즌 순위 알려줘']);
      expect(suggestions.seasonRange, '2025~2026 시즌');
    });
  });

  group('rate', () {
    test('posts the rating', () async {
      final (source, adapter) = _source(
        FakeHttpClientAdapter.response('', statusCode: 204),
      );
      await source.rate(
        answerId: 'a1',
        installId: _installId,
        rating: AskRating.bad,
      );
      expect(adapter.lastRequest?.path, '/ask-record/a1/feedback');
      expect(adapter.lastRequest?.data, {
        'installId': _installId,
        'rating': 'BAD',
      });
    });

    test('treats 409 (already rated) as done', () async {
      final (source, _) = _source(
        FakeHttpClientAdapter.response('', statusCode: 409),
      );
      await source.rate(
        answerId: 'a1',
        installId: _installId,
        rating: AskRating.good,
      );
    });

    test('404 is not found', () async {
      final (source, _) = _source(
        FakeHttpClientAdapter.response('', statusCode: 404),
      );
      await expectLater(
        source.rate(
          answerId: 'a1',
          installId: _installId,
          rating: AskRating.good,
        ),
        throwsA(isA<NotFoundException>()),
      );
    });
  });

  test('cellText keeps server text and prints numbers as they are', () {
    expect(AskTableModel.cellText('.352'), '.352');
    expect(AskTableModel.cellText('160⅓'), '160⅓');
    expect(AskTableModel.cellText(12), '12');
    expect(AskTableModel.cellText(2.5), '2.5');
    expect(AskTableModel.cellText(null), AskTable.emptyCell);
    expect(AskTableModel.cellText(''), AskTable.emptyCell);
  });
}
