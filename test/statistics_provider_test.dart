import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:know_your_expenses/features/home/model/group_model.dart';
import 'package:know_your_expenses/features/home/view_model/view_model_group.dart';
import 'package:know_your_expenses/features/transaction/model/model_statistics.dart';
import 'package:know_your_expenses/features/transaction/model/model_transaction.dart';
import 'package:know_your_expenses/features/transaction/view_model/view_model_statistics.dart';
import 'package:know_your_expenses/features/transaction/view_model/view_model_transaction.dart';

import 'statistics_calculator_test.dart' show statsTransaction;

void main() {
  final today = DateTime(2026, 11, 19);

  test(
    'Defaults, draft cancellation, atomic apply, selection reset and future clamp',
    () {
      final container = ProviderContainer(
        overrides: [statisticsTodayProvider.overrideWith((ref) => today)],
      );
      addTearDown(container.dispose);
      final draftSubscription = container.listen(
        statisticsDraftProvider,
        (_, _) {},
      );
      final original = container.read(statisticsFilterProvider);
      expect(original.spaceId, 'all');
      expect(original.period, StatisticsPeriod.month);
      expect(container.read(statisticsSortProvider), StatisticsSort.newest);
      container
          .read(statisticsDraftProvider.notifier)
          .update(original.copyWith(spaceId: 'personal'));
      expect(container.read(statisticsFilterProvider).spaceId, 'all');
      container
          .read(statisticsSelectionProvider.notifier)
          .toggle(const StatisticsCategoryKey('food'));
      container
          .read(statisticsFilterProvider.notifier)
          .apply(container.read(statisticsDraftProvider));
      expect(container.read(statisticsFilterProvider).spaceId, 'personal');
      expect(container.read(statisticsSelectionProvider), isNull);
      container
          .read(statisticsFilterProvider.notifier)
          .apply(original.copyWith(month: const StatisticsMonth(2027, 1)));
      expect(
        container.read(statisticsFilterProvider).month,
        const StatisticsMonth(2026, 11),
      );
      draftSubscription.close();
    },
  );

  test(
    'Sorting leaves category selection, chart snapshot and source subscriptions intact',
    () {
      var reads = 0;
      final container = ProviderContainer(
        overrides: [
          statisticsTodayProvider.overrideWith((ref) => today),
          statisticsTransactionsProvider.overrideWith((ref) {
            reads++;
            return AsyncData([
              statsTransaction('old', date: DateTime(2026, 11, 1)),
              statsTransaction('new'),
            ]);
          }),
        ],
      );
      addTearDown(container.dispose);
      final before = container.read(statisticsSnapshotProvider).requireValue;
      container
          .read(statisticsSelectionProvider.notifier)
          .toggle(const StatisticsCategoryKey('food'));
      expect(
        container.read(statisticsSortedTransactionsProvider).first.id,
        'new',
      );
      container
          .read(statisticsSortProvider.notifier)
          .select(StatisticsSort.oldest);
      expect(
        container.read(statisticsSortedTransactionsProvider).first.id,
        'old',
      );
      expect(
        container.read(statisticsSnapshotProvider).requireValue,
        same(before),
      );
      expect(
        container.read(statisticsSelectionProvider),
        const StatisticsCategoryKey('food'),
      );
      expect(reads, 1);
    },
  );

  test(
    'Incomplete and failed sources cannot become zero or partial statistics',
    () {
      final rows = [statsTransaction('one')];
      expect(
        combineStatisticsSources([
          AsyncData(rows),
          const AsyncLoading(),
        ]).isLoading,
        isTrue,
      );
      expect(
        combineStatisticsSources([
          AsyncData(rows),
          AsyncError(StateError('offline'), StackTrace.current),
        ]).hasError,
        isTrue,
      );
      expect(
        combineStatisticsSources([
          AsyncData(rows),
          const AsyncData([]),
        ]).requireValue.length,
        1,
      );
    },
  );

  test(
    'All spaces waits for group metadata and propagates its failure instead of empty legacy data',
    () async {
      final group = GroupModel(
        id: 'home',
        name: 'Home',
        adminId: 'owner',
        members: ['owner'],
        memberLimits: {},
        type: 'split',
      );
      final metadata = StreamController<GroupModel?>();
      addTearDown(metadata.close);
      final container = ProviderContainer(
        overrides: [
          statisticsTodayProvider.overrideWith((ref) => today),
          userGroupsStreamProvider.overrideWith((ref) => Stream.value([group])),
          personalTransactionsStreamProvider.overrideWith(
            (ref) => Stream.value([statsTransaction('personal')]),
          ),
          groupByIdStreamProvider(
            'home',
          ).overrideWith((ref) => metadata.stream),
          groupTransactionsStreamByIdProvider(
            'home',
          ).overrideWith((ref) => Stream.value(<TransactionModel>[])),
        ],
      );
      addTearDown(container.dispose);
      container.listen(statisticsSnapshotProvider, (_, _) {});
      await container.pump();
      expect(container.read(statisticsSnapshotProvider).isLoading, isTrue);
      final failure = expectLater(
        container.read(groupByIdStreamProvider('home').future),
        throwsStateError,
      );
      metadata.addError(StateError('permission denied'));
      await failure;
      await container.pump();
      expect(container.read(statisticsSnapshotProvider).hasError, isTrue);
    },
  );
}
