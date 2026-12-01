import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/home/domain/entities/home_mode.dart';

void main() {
  group('homeModeOf', () {
    HomeMode mode({bool today = false, String? latest}) => homeModeOf(
      hasTodayGames: today,
      latestFinishedGameDate: latest,
      today: '2026-12-01',
    );

    test('a game today keeps the season home', () {
      expect(mode(today: true, latest: '2026-11-08'), HomeMode.season);
    });

    test('a game finished within 7 days keeps the season home', () {
      expect(mode(latest: '2026-11-24'), HomeMode.season);
    });

    test('switches to the offseason home after 7 days', () {
      expect(mode(latest: '2026-11-23'), HomeMode.offseason);
      expect(mode(latest: '2026-11-08'), HomeMode.offseason);
    });

    test('no finished game at all is the offseason home', () {
      expect(mode(), HomeMode.offseason);
    });

    test('an unreadable date keeps the season home', () {
      expect(mode(latest: 'bad'), HomeMode.season);
    });
  });

  group('endedSeasonYear', () {
    test('uses the last finished game year', () {
      expect(
        endedSeasonYear(
          latestFinishedGameDate: '2026-11-08',
          today: DateTime(2027, 1, 10),
        ),
        2026,
      );
    });

    test('falls back to last year until March', () {
      expect(
        endedSeasonYear(latestFinishedGameDate: null, today: DateTime(2027, 2)),
        2026,
      );
      expect(
        endedSeasonYear(
          latestFinishedGameDate: null,
          today: DateTime(2026, 12),
        ),
        2026,
      );
    });
  });
}
