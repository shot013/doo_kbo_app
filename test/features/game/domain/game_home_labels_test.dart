import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/game/domain/entities/game.dart';
import 'package:jikgwan/features/game/domain/entities/game_status.dart';
import 'package:jikgwan/features/game/domain/usecases/get_next_game.dart';

/// 2026-04-18 (토) 18:30 KST 잠실 두산 vs LG.
Game _game({
  String id = 'g1',
  String date = '2026-04-18',
  DateTime? scheduledAt,
  GameStatus status = GameStatus.scheduled,
  DateTime? updatedAt,
  String? stadium = '잠실',
  String home = 'OB',
  String homeName = '두산 베어스',
  String away = 'LG',
  String awayName = 'LG 트윈스',
}) => Game(
  id: id,
  seasonYear: 2026,
  gameDate: date,
  scheduledAt: scheduledAt ?? DateTime.utc(2026, 4, 18, 9, 30),
  stadium: stadium,
  homeTeamCode: home,
  homeTeamName: homeName,
  awayTeamCode: away,
  awayTeamName: awayName,
  homeScore: null,
  awayScore: null,
  homeStarterPitcher: null,
  awayStarterPitcher: null,
  currentInning: null,
  status: status,
  updatedAt: updatedAt,
);

/// 20:00 KST
final _collectedAt = DateTime.utc(2026, 4, 18, 11);
final _beforeStart = DateTime.utc(2026, 4, 18, 9);
final _afterStart = DateTime.utc(2026, 4, 18, 10);

void main() {
  test('startTimeLabel is the KST start time', () {
    expect(_game().startTimeLabel, '18:30');
  });

  test('metaPlaceLabel adds the start time only before the game', () {
    expect(_game().metaPlaceLabel, '18:30 잠실');
    expect(_game(status: GameStatus.inProgress).metaPlaceLabel, '잠실');
    expect(
      _game(status: GameStatus.finished, stadium: null).metaPlaceLabel,
      '',
    );
    expect(_game(stadium: null).metaPlaceLabel, '18:30');
  });

  test('starter labels leave out a missing starter (KAN-179)', () {
    final game = Game(
      id: 'g',
      seasonYear: 2026,
      gameDate: '2026-04-18',
      scheduledAt: DateTime.utc(2026, 4, 18, 9, 30),
      stadium: '잠실',
      homeTeamCode: 'OB',
      homeTeamName: '두산 베어스',
      awayTeamCode: 'LG',
      awayTeamName: 'LG 트윈스',
      homeScore: null,
      awayScore: null,
      homeStarterPitcher: ' ',
      awayStarterPitcher: '임찬규',
      currentInning: null,
      status: GameStatus.scheduled,
    );
    expect(game.awayStarterLabel, '선발 임찬규');
    expect(game.homeStarterLabel, '');
    expect(_game().homeStarterLabel, '');
  });

  test('home card and row labels (KAN-179)', () {
    expect(_game().cardHeadLabel, '18:30 잠실 · 경기 예정');
    expect(_game(status: GameStatus.inProgress).cardHeadLabel, '오늘 잠실');
    expect(
      _game(status: GameStatus.inProgress, stadium: null).cardHeadLabel,
      '오늘',
    );
    expect(_game(status: GameStatus.finished).cardHeadLabel, '잠실 · 경기 종료');
    expect(_game(status: GameStatus.inProgress).inningLabel, '진행 중');
    expect(_game().rowStateLabel, '18:30');
    expect(
      _game(scheduledAt: DateTime.utc(2026, 4, 17, 15)).rowStateLabel,
      '경기 예정',
    );
    expect(_game(status: GameStatus.cancelled).rowStateLabel, '경기 취소');
    expect(_game(status: GameStatus.postponed).rowStateLabel, '경기 연기');
    expect(_game(status: GameStatus.cancelled).timeAndStadiumLabel, '18:30 잠실');
    expect(
      _game(scheduledAt: DateTime.utc(2026, 4, 17, 15)).timeAndStadiumLabel,
      '잠실',
    );
  });

  group('baseTimeLabel (B6)', () {
    test('a live game shows the collection time', () {
      final game = _game(
        status: GameStatus.inProgress,
        updatedAt: _collectedAt,
      );
      expect(game.baseTimeLabel(_afterStart), '20:00 기준');
    });

    test('a scheduled game shows it only after its start time', () {
      final game = _game(updatedAt: _collectedAt);
      expect(game.baseTimeLabel(_beforeStart), isNull);
      expect(game.baseTimeLabel(_afterStart), '20:00 기준');
    });

    test('finished, cancelled, or no server time shows nothing', () {
      expect(
        _game(
          status: GameStatus.finished,
          updatedAt: _collectedAt,
        ).baseTimeLabel(_afterStart),
        isNull,
      );
      expect(
        _game(
          status: GameStatus.cancelled,
          updatedAt: _collectedAt,
        ).baseTimeLabel(_afterStart),
        isNull,
      );
      expect(
        _game(status: GameStatus.inProgress).baseTimeLabel(_afterStart),
        isNull,
      );
    });
  });

  group('nextGameLabel (B3)', () {
    test('names the date, time, stadium, and the opponent of the team', () {
      final game = _game(
        date: '2026-04-21',
        scheduledAt: DateTime.utc(2026, 4, 21, 9, 30),
        stadium: '문학',
        home: 'SS',
        homeName: 'SSG 랜더스',
      );
      expect(game.nextGameLabel('LG'), '04.21 (화) 18:30 · 문학 SSG전');
      expect(game.nextGameLabel('SS'), '04.21 (화) 18:30 · 문학 LG전');
    });

    test('leaves out a missing stadium', () {
      expect(_game(stadium: null).nextGameLabel('LG'), '04.18 (토) 18:30 · 두산전');
    });
  });

  test('previewHeadLabel names the date and the stadium', () {
    expect(_game().previewHeadLabel, '04.18 (토) · 잠실');
    expect(_game(stadium: null).previewHeadLabel, '04.18 (토)');
  });

  test('state helpers', () {
    expect(_game(status: GameStatus.finished).isFinished, isTrue);
    expect(_game(status: GameStatus.cancelled).isCancelledOrPostponed, isTrue);
    expect(_game(status: GameStatus.postponed).isCancelledOrPostponed, isTrue);
    expect(_game().isCancelledOrPostponed, isFalse);
    expect(_game().involves('LG'), isTrue);
    expect(_game().involves('OB'), isTrue);
    expect(_game().involves('NC'), isFalse);
  });

  group('nextGameAfter', () {
    test('skips today and earlier and picks the earliest later game', () {
      final today = _game(id: 'today');
      final stale = _game(id: 'stale', date: '2026-04-17');
      final later = _game(
        id: 'later',
        date: '2026-04-22',
        scheduledAt: DateTime.utc(2026, 4, 22, 9, 30),
      );
      final next = _game(
        id: 'next',
        date: '2026-04-21',
        scheduledAt: DateTime.utc(2026, 4, 21, 5),
      );
      expect(
        nextGameAfter([stale, today, later, next], '2026-04-18')?.id,
        'next',
      );
    });

    test('is null without a later game', () {
      expect(nextGameAfter([_game()], '2026-04-18'), isNull);
      expect(nextGameAfter(const [], '2026-04-18'), isNull);
    });
  });

  group('opening schedule labels (KAN-174)', () {
    test('a 00:00 KST schedule has no start time', () {
      expect(_game().hasStartTime, isTrue);
      expect(
        _game(scheduledAt: DateTime.utc(2026, 4, 17, 15)).hasStartTime,
        isFalse,
      );
      expect(_game().startTimeOrEmpty, '18:30');
      expect(
        _game(scheduledAt: DateTime.utc(2026, 4, 17, 15)).startTimeOrEmpty,
        '',
      );
    });

    test('names the opponent and home or away with the stadium', () {
      expect(_game().opponentCodeOf('LG'), 'OB');
      expect(_game().opponentLabelOf('LG'), '두산전');
      expect(_game().opponentLabelOf('OB'), 'LG전');
      expect(_game().homeAwayPlaceOf('OB'), '홈 · 잠실');
      expect(_game().homeAwayPlaceOf('LG'), '원정 · 잠실');
      expect(_game(stadium: null).homeAwayPlaceOf('LG'), '원정');
    });
  });
}
