import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/storage/shared_preferences_provider.dart';
import 'package:jikgwan/features/favorite_team/presentation/providers/favorite_team_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> _container(Map<String, Object> prefs) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sharedPreferences = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(sharedPreferences)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test(
    'the MY team prompt starts open and stays closed once dismissed',
    () async {
      final container = await _container({});
      expect(
        await container.read(myTeamPromptDismissedProvider.future),
        isFalse,
      );

      await container.read(myTeamPromptDismissedProvider.notifier).dismiss();
      expect(container.read(myTeamPromptDismissedProvider).value, isTrue);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('favorite_team_prompt_dismissed'), isTrue);
    },
  );

  test('a stored dismissal is read back on the next launch', () async {
    final container = await _container({
      'favorite_team_prompt_dismissed': true,
    });
    expect(await container.read(myTeamPromptDismissedProvider.future), isTrue);
  });
}
