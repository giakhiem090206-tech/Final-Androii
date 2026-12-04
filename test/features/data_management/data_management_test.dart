import 'package:flutter_test/flutter_test.dart';
import 'package:final_app/features/data_management/domain/services/backup_restore_service.dart';
import 'package:final_app/features/data_management/domain/services/conflict_resolution_service.dart';

void main() {
  group('BackupRestoreService Encryption & Decryption Tests', () {
    test('Encrypts and decrypts backup JSON successfully with password', () {
      final service = BackupRestoreService();
      const password = 'securePassword123';

      final sampleData = <String, dynamic>{
        'version': '1.0',
        'exportedAt': DateTime(2025, 5, 20).toIso8601String(),
        'uid': 'test_user_123',
        'collections': {
          'transactions': [
            {'id': 'tx_1', 'title': 'Phở bò', 'amountMinor': 5000000},
          ],
          'budgets': <dynamic>[],
        },
      };

      final encrypted = service.encryptBackup(data: sampleData, password: password);

      // Ciphertext must not leak plaintext
      expect(encrypted, isNot(contains('Phở bò')));
      expect(encrypted, isNot(contains('tx_1')));

      final decrypted = service.decryptBackup(encryptedFileContent: encrypted, password: password);
      expect(decrypted, sampleData);

      // Same data encrypted twice uses a fresh IV -> different ciphertext
      expect(service.encryptBackup(data: sampleData, password: password), isNot(encrypted));
    });

    test('Decrypting with the wrong password fails', () {
      final service = BackupRestoreService();
      final encrypted = service.encryptBackup(
        data: {'collections': {'transactions': <dynamic>[]}},
        password: 'correct-password',
      );

      expect(
        () => service.decryptBackup(encryptedFileContent: encrypted, password: 'wrong-password'),
        throwsA(anything),
      );
    });

    test('Preview backup counts parses collection item counts correctly', () {
      final service = BackupRestoreService();
      final sampleDecryptedData = {
        'version': '1.0',
        'collections': {
          'transactions': [
            {'id': '1'},
            {'id': '2'},
          ],
          'budgets': [
            {'id': '1'},
          ],
          'categories': [],
        }
      };

      final counts = service.previewBackupCounts(sampleDecryptedData);
      expect(counts['transactions'], 2);
      expect(counts['budgets'], 1);
      expect(counts['categories'], 0);
    });
  });

  group('ConflictResolutionService Last-Write-Wins (LWW) Tests', () {
    test('Resolves conflict in favor of local item when local updatedAt is newer', () {
      final now = DateTime.now();
      final olderTime = now.subtract(const Duration(minutes: 10));

      final localItem = {
        'id': 'item_1',
        'name': 'Local Version',
        'updatedAt': now.toIso8601String(),
      };

      final remoteItem = {
        'id': 'item_1',
        'name': 'Remote Version',
        'updatedAt': olderTime.toIso8601String(),
      };

      final resolved = ConflictResolutionService.resolveLastWriteWins(
        localItem: localItem,
        remoteItem: remoteItem,
      );

      expect(resolved['name'], 'Local Version');
    });

    test('Resolves conflict in favor of remote item when remote updatedAt is newer', () {
      final now = DateTime.now();
      final olderTime = now.subtract(const Duration(minutes: 10));

      final localItem = {
        'id': 'item_1',
        'name': 'Local Version',
        'updatedAt': olderTime.toIso8601String(),
      };

      final remoteItem = {
        'id': 'item_1',
        'name': 'Remote Version',
        'updatedAt': now.toIso8601String(),
      };

      final resolved = ConflictResolutionService.resolveLastWriteWins(
        localItem: localItem,
        remoteItem: remoteItem,
      );

      expect(resolved['name'], 'Remote Version');
    });
  });

  group('ConflictResolutionService Soft-Delete Tests', () {
    test('Filters out soft-deleted items where deletedAt is present', () {
      final items = [
        {'id': '1', 'name': 'Active Item', 'deletedAt': null},
        {'id': '2', 'name': 'Deleted Item', 'deletedAt': DateTime.now().toIso8601String()},
        {'id': '3', 'name': 'Another Active', 'deletedAt': null},
      ];

      final activeItems = ConflictResolutionService.filterActiveItems(items);
      expect(activeItems.length, 2);
      expect(activeItems[0]['id'], '1');
      expect(activeItems[1]['id'], '3');
    });

    test('Correctly identifies isDeleted status', () {
      final activeItem = {'id': '1', 'deletedAt': null};
      final deletedItem = {'id': '2', 'deletedAt': DateTime.now().toIso8601String()};

      expect(ConflictResolutionService.isDeleted(activeItem), false);
      expect(ConflictResolutionService.isDeleted(deletedItem), true);
    });
  });
}
