import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pgpulse/data/local_data_store.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/providers.dart';
import 'package:pgpulse/features/auth/auth_provider.dart';
import 'package:pgpulse/features/auth/demo_accounts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'owner-created Warden credentials require an active assignment',
    () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          localDataStoreProvider.overrideWithValue(LocalDataStore(preferences)),
        ],
      );
      addTearDown(container.dispose);
      container.read(planProvider.notifier).setPlan(PgPlan.pro);

      final draft = await DemoAccountDraft.create(
        name: 'Raja',
        email: 'raja@example.com',
        phone: '9841011000',
        password: 'LocalPass123',
      );
      await container
          .read(demoAccountsProvider.notifier)
          .add(draft.toAccount(UserRole.warden));
      expect(
        container
            .read(staffProvider.notifier)
            .add(
              name: 'Raja',
              phone: '9841011000',
              email: 'raja@example.com',
              building: 'Balaji PG',
              pgId: 'pg_balaji',
            ),
        isTrue,
      );

      expect(
        await container
            .read(authProvider.notifier)
            .loginWithCredentials(
              email: 'raja@example.com',
              password: 'LocalPass123',
            ),
        isTrue,
      );
      expect(container.read(authProvider)?.role, UserRole.warden);
      expect(
        container
            .read(staffProvider)
            .singleWhere((member) => member.phone == '9841011000')
            .pgId,
        'pg_balaji',
      );

      await container.read(authProvider.notifier).logout();
      await container
          .read(demoAccountsProvider.notifier)
          .removeWarden('9841011000');
      container
          .read(staffProvider.notifier)
          .update(
            container
                .read(staffProvider)
                .singleWhere((member) => member.phone == '9841011000')
                .copyWith(active: false),
          );
      expect(
        await container
            .read(authProvider.notifier)
            .loginWithCredentials(
              email: 'raja@example.com',
              password: 'LocalPass123',
            ),
        isFalse,
      );
    },
  );
}
