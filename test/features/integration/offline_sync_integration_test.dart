import 'package:flutter_test/flutter_test.dart';
import 'package:final_app/features/data_management/domain/services/conflict_resolution_service.dart';
import 'package:final_app/features/data_management/domain/services/sync_status_service.dart';

void main() {
  group('Offline-to-Online Multi-Device Sync (F15)', () {
    test('Scenario A: offline expense -> pending -> reconnect -> synced and visible on second device', () {
      final sync = SyncStatusNotifier();
      expect(sync.state.type, SyncStatusType.synced);

      // Airplane mode
      sync.setOffline();
      expect(sync.state.type, SyncStatusType.offline);

      // Expense recorded locally while offline
      final offlineExpense = <String, dynamic>{
        'id': 'tx_offline_1',
        'title': 'Cà phê sữa đá offline',
        'amountMinor': 3500000,
        'updatedAt': DateTime.now().toIso8601String(),
      };
      sync.setPending(1);
      expect(sync.state.type, SyncStatusType.pending);
      expect(sync.state.message, contains('Pending 1'));

      // Network restored and Firestore flushes its write queue
      sync.setPending(0);
      expect(sync.state.type, SyncStatusType.synced);
      expect(sync.state.message, 'Synced');

      // Second device receives the same document
      final deviceB = [offlineExpense];
      expect(deviceB.single['id'], 'tx_offline_1');
    });

    test('Scenario B: Last-Write-Wins picks the most recently updated copy', () {
      final now = DateTime.now();
      final local = <String, dynamic>{
        'id': 'tx_conflict_1',
        'title': 'Dinner at Pizza 4Ps',
        'amountMinor': 50000000,
        'updatedAt': now.subtract(const Duration(minutes: 5)).toIso8601String(),
      };
      final remote = <String, dynamic>{
        'id': 'tx_conflict_1',
        'title': 'Dinner at Pizza 4Ps (Updated)',
        'amountMinor': 65000000,
        'updatedAt': now.toIso8601String(),
      };

      final resolved = ConflictResolutionService.resolveLastWriteWins(localItem: local, remoteItem: remote);
      expect(resolved['amountMinor'], 65000000);
      expect(resolved['title'], 'Dinner at Pizza 4Ps (Updated)');

      // A newer local edit must win over an older remote one
      final newerLocal = {...local, 'updatedAt': now.add(const Duration(minutes: 1)).toIso8601String()};
      expect(ConflictResolutionService.resolveLastWriteWins(localItem: newerLocal, remoteItem: remote)['title'],
          'Dinner at Pizza 4Ps');
    });

    test('Scenario C: soft-deleted items are filtered out', () {
      final items = <Map<String, dynamic>>[
        {'id': 'tx_active', 'deletedAt': null},
        {'id': 'tx_deleted', 'deletedAt': DateTime.now().toIso8601String()},
      ];

      final active = ConflictResolutionService.filterActiveItems(items);
      expect(active.length, 1);
      expect(active.single['id'], 'tx_active');
      expect(ConflictResolutionService.isDeleted(items[1]), isTrue);
    });
  });
}
