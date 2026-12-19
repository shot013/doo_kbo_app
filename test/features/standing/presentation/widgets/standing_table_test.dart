import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/standing/domain/entities/standing.dart';
import 'package:jikgwan/features/standing/presentation/widgets/standing_table.dart';

void main() {
  testWidgets(
    'renders a row per team, truncating the team name to its first word',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StandingTable(
              standings: [
                Standing(
                  seasonYear: 2026,
                  teamCode: 'LG',
                  teamName: 'LG 트윈스',
                  rank: 1,
                  gamesPlayed: 110,
                  wins: 65,
                  losses: 44,
                  draws: 1,
                  winRate: '0.596',
                  gamesBehind: '0.0',
                  streak: '1승',
                  last10: '5승0무5패',
                  homeRecord: '32-1-21',
                  awayRecord: '33-0-23',
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('LG'), findsOneWidget);
      expect(find.text('LG 트윈스'), findsNothing);
      expect(find.text('.596'), findsOneWidget);
      expect(find.text('-'), findsOneWidget);
      expect(find.text('게임차'), findsOneWidget);
      expect(find.text('무'), findsOneWidget);
    },
  );

  testWidgets('opens the tapped team', (tester) async {
    String? tapped;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StandingTable(
            standings: const [_lg],
            favoriteTeamCode: 'LG',
            onTeamTap: (code) => tapped = code,
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    await tester.tap(find.text('LG'));
    expect(tapped, 'LG');
  });

  testWidgets('draws the postseason line below the last postseason rank', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StandingTable(
            standings: [for (var rank = 1; rank <= 7; rank++) _rank(rank)],
          ),
        ),
      ),
    );

    expect(find.text(StandingTable.postseasonLineLabel), findsOneWidget);
    final line = tester.getTopLeft(
      find.text(StandingTable.postseasonLineLabel),
    );
    expect(tester.getTopLeft(find.text('T5')).dy, lessThan(line.dy));
    expect(tester.getTopLeft(find.text('T6')).dy, greaterThan(line.dy));
  });

  testWidgets('no postseason line when every team is inside the cutoff', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StandingTable(
            standings: [for (var rank = 1; rank <= 3; rank++) _rank(rank)],
          ),
        ),
      ),
    );

    expect(find.text(StandingTable.postseasonLineLabel), findsNothing);
  });

  testWidgets('large text hides logos and the draws column', (tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: MaterialApp(
          home: Scaffold(body: StandingTable(standings: [_lg])),
        ),
      ),
    );

    expect(find.text('무'), findsNothing);
    expect(find.text('차'), findsOneWidget);
    expect(find.text('게임차'), findsNothing);
  });
}

Standing _rank(int rank) => Standing(
  seasonYear: 2026,
  teamCode: 'T$rank',
  teamName: 'T$rank',
  rank: rank,
  gamesPlayed: 10,
  wins: 10 - rank,
  losses: rank,
  draws: 0,
  winRate: '0.500',
  gamesBehind: '${rank - 1}.0',
  streak: null,
  last10: null,
  homeRecord: null,
  awayRecord: null,
);

const _lg = Standing(
  seasonYear: 2026,
  teamCode: 'LG',
  teamName: 'LG 트윈스',
  rank: 1,
  gamesPlayed: 110,
  wins: 65,
  losses: 44,
  draws: 1,
  winRate: '0.596',
  gamesBehind: '0.0',
  streak: null,
  last10: null,
  homeRecord: null,
  awayRecord: null,
);
