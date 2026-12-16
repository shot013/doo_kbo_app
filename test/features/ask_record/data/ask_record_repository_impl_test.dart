import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/error/exceptions.dart';
import 'package:jikgwan/core/error/failures.dart';
import 'package:jikgwan/core/network/network_info.dart';
import 'package:jikgwan/core/utils/result.dart';
import 'package:jikgwan/features/ask_record/data/datasources/ask_record_local_data_source.dart';
import 'package:jikgwan/features/ask_record/data/datasources/ask_record_remote_data_source.dart';
import 'package:jikgwan/features/ask_record/data/repositories/ask_record_repository_impl.dart';
import 'package:jikgwan/features/ask_record/domain/entities/ask_outcome.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Network implements NetworkInfo {
  _Network(this.connected);

  bool connected;

  @override
  Future<bool> get isConnected async => connected;
}

class _Remote implements AskRecordRemoteDataSource {
  Object? askError;
  Object? suggestionsError;
  AskSuggestions suggestions = const AskSuggestions(
    questions: ['서버 질문?'],
    seasonRange: '2026 시즌',
  );
  String? lastInstallId;

  @override
  Future<AskReply> ask({
    required String installId,
    required String question,
  }) async {
    lastInstallId = installId;
    final error = askError;
    if (error != null) throw error;
    return AskOutOfScope(answerId: 'a', question: question, seasonRange: null);
  }

  @override
  Future<AskSuggestions> getSuggestions() async {
    final error = suggestionsError;
    if (error != null) throw error;
    return suggestions;
  }

  @override
  Future<void> rate({
    required String answerId,
    required String installId,
    required AskRating rating,
  }) async {}
}

Future<(AskRecordRepositoryImpl, _Remote, _Network)> _repository() async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final remote = _Remote();
  final network = _Network(true);
  return (
    AskRecordRepositoryImpl(
      remote: remote,
      local: AskRecordLocalDataSourceImpl(preferences),
      networkInfo: network,
      installId: () => 'install-1',
    ),
    remote,
    network,
  );
}

void main() {
  test('offline does not call the server', () async {
    final (repository, remote, network) = await _repository();
    network.connected = false;
    final result = await repository.ask('q');
    expect((result as Err).failure, isA<NetworkFailure>());
    expect(remote.lastInstallId, isNull);
  });

  test('sends the usage install id', () async {
    final (repository, remote, _) = await _repository();
    final result = await repository.ask('q');
    expect((result as Ok).value, isA<AskOutOfScope>());
    expect(remote.lastInstallId, 'install-1');
  });

  test('429 is an Ok limit, not a failure', () async {
    final (repository, remote, _) = await _repository();
    remote.askError = const AskLimitedException(
      AskLimitKind.installDaily,
      3600,
    );
    final result = await repository.ask('q');
    expect(
      (result as Ok).value,
      const AskLimited(
        kind: AskLimitKind.installDaily,
        retryAfter: Duration(hours: 1),
      ),
    );
  });

  test('server errors become ServerFailure', () async {
    final (repository, remote, _) = await _repository();
    remote.askError = const ServerException();
    final result = await repository.ask('q');
    expect((result as Err).failure, isA<ServerFailure>());
  });

  test('suggestions fall back to the app list when the server fails', () async {
    final (repository, remote, _) = await _repository();
    remote.suggestionsError = const ServerException();
    final result = await repository.getSuggestions();
    final suggestions = (result as Ok<AskSuggestions>).value;
    expect(suggestions.questions, kAskFallbackSuggestions);
    expect(suggestions.seasonRange, isNull);
  });

  test('a lock survives until its time and then expires', () async {
    final (repository, _, _) = await _repository();
    final now = DateTime.utc(2026, 12, 16, 12);
    repository.saveLock(
      AskLock(
        kind: AskLimitKind.globalDaily,
        until: now.add(const Duration(hours: 3)),
      ),
    );
    expect(repository.activeLock(now)?.kind, AskLimitKind.globalDaily);
    expect(repository.activeLock(now.add(const Duration(hours: 3))), isNull);
  });
}
