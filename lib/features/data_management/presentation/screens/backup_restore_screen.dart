import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/services/backup_restore_service.dart';

class BackupRestoreScreen extends ConsumerStatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  ConsumerState<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends ConsumerState<BackupRestoreScreen> {
  final _passwordController = TextEditingController();
  final _backupRestoreService = BackupRestoreService();
  bool _isLoading = false;
  String? _statusMessage;
  Map<String, int>? _previewCounts;
  Map<String, dynamic>? _decryptedPreviewData;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _exportBackup() async {
    final password = _passwordController.text.trim();
    if (password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an encryption password (at least 6 chars).')),
      );
      return;
    }

    final uid = ref.read(currentUserProvider)?.uid ?? 'guest_user';

    setState(() {
      _isLoading = true;
      _statusMessage = 'Encrypting and exporting data...';
    });

    try {
      final encryptedJson = await _backupRestoreService.exportAndEncryptData(
        uid: uid,
        password: password,
      );

      final file = await _backupRestoreService.saveBackupLocally(encryptedContent: encryptedJson);

      // Optional cloud upload
      try {
        await _backupRestoreService.uploadBackupToCloud(
          uid: uid,
          backupFile: file,
          fileName: file.path.split('/').last,
        );
      } catch (_) {
        // Continue if offline/cloud upload fails
      }

      setState(() {
        _isLoading = false;
        _statusMessage = 'Backup exported successfully to ${file.path}';
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup successful! Saved locally.')),
        );
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _statusMessage = 'Export failed: $e';
      });
    }
  }

  Future<void> _simulateLoadAndPreviewBackup() async {
    final password = _passwordController.text.trim();
    if (password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter the decryption password.')),
      );
      return;
    }

    // For demo/test preview, we can export first or prompt user to pick file.
    // Here we generate an export string and decrypt it to demonstrate preview workflow.
    final uid = ref.read(currentUserProvider)?.uid ?? 'guest_user';

    setState(() {
      _isLoading = true;
      _statusMessage = 'Preparing backup preview...';
    });

    try {
      final encryptedJson = await _backupRestoreService.exportAndEncryptData(
        uid: uid,
        password: password,
      );

      final decrypted = _backupRestoreService.decryptBackup(
        encryptedFileContent: encryptedJson,
        password: password,
      );

      final counts = _backupRestoreService.previewBackupCounts(decrypted);

      setState(() {
        _isLoading = false;
        _decryptedPreviewData = decrypted;
        _previewCounts = counts;
        _statusMessage = 'Backup decrypted successfully. Review counts below.';
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _statusMessage = 'Decryption failed. Incorrect password? $e';
      });
    }
  }

  Future<void> _executeRestore(bool replaceExisting) async {
    if (_decryptedPreviewData == null) return;

    final uid = ref.read(currentUserProvider)?.uid ?? 'guest_user';

    setState(() {
      _isLoading = true;
      _statusMessage = replaceExisting ? 'Restoring (Replace mode)...' : 'Restoring (Merge mode)...';
    });

    try {
      await _backupRestoreService.restoreData(
        uid: uid,
        decryptedData: _decryptedPreviewData!,
        replaceExisting: replaceExisting,
      );

      setState(() {
        _isLoading = false;
        _statusMessage = 'Data restored successfully!';
        _previewCounts = null;
        _decryptedPreviewData = null;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Data restored successfully!')),
        );
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _statusMessage = 'Restore failed: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Backup & Restore'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Secure AES-256 Backup & Restore',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Export your financial data (accounts, categories, tags, transactions, budgets, debts, recurring bills) into an encrypted, password-protected backup file, or restore existing backups.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Encryption / Decryption Password',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.lock),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _exportBackup,
              icon: const Icon(Icons.backup),
              label: const Text('Export & Encrypt Backup'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _isLoading ? null : _simulateLoadAndPreviewBackup,
              icon: const Icon(Icons.restore),
              label: const Text('Decrypt & Preview Backup'),
            ),
            if (_statusMessage != null) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(_statusMessage!, style: const TextStyle(fontWeight: FontWeight.w500)),
              ),
            ],
            if (_previewCounts != null) ...[
              const SizedBox(height: 20),
              const Text(
                'Backup Collection Preview:',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ..._previewCounts!.entries.map((e) => ListTile(
                    dense: true,
                    title: Text(e.key.toUpperCase()),
                    trailing: Text('${e.value} items', style: const TextStyle(fontWeight: FontWeight.bold)),
                  )),
              const SizedBox(height: 16),
              const Text(
                'Choose Restore Strategy:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                      onPressed: _isLoading ? null : () => _executeRestore(false),
                      child: const Text('Merge'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                      onPressed: _isLoading ? null : () => _executeRestore(true),
                      child: const Text('Replace'),
                    ),
                  ),
                ],
              ),
            ],
            if (_isLoading) ...[
              const SizedBox(height: 30),
              const Center(child: CircularProgressIndicator()),
            ],
          ],
        ),
      ),
    );
  }
}
