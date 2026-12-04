import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:crypto/crypto.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path_provider/path_provider.dart';

class BackupRestoreService {
  final FirebaseFirestore? _firestoreOverride;
  final FirebaseStorage? _storageOverride;

  BackupRestoreService({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  })  : _firestoreOverride = firestore,
        _storageOverride = storage;

  // Resolved lazily so the pure encryption helpers can be used (and unit-tested) without Firebase.
  FirebaseFirestore get _firestore => _firestoreOverride ?? FirebaseFirestore.instance;
  FirebaseStorage get _storage => _storageOverride ?? FirebaseStorage.instance;

  /// Collections to export/import
  static const List<String> collections = [
    'accounts',
    'categories',
    'tags',
    'transactions',
    'budgets',
    'debts',
    'recurring',
  ];

  /// Derives a 32-byte AES key from the user-provided password using SHA-256.
  enc.Key _deriveKey(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return enc.Key(Uint8List.fromList(digest.bytes));
  }

  /// Exports all user data across all collections into an AES-256 encrypted JSON string.
  Future<String> exportAndEncryptData({
    required String uid,
    required String password,
  }) async {
    final Map<String, dynamic> exportData = {
      'version': '1.0',
      'exportedAt': DateTime.now().toIso8601String(),
      'uid': uid,
      'collections': {},
    };

    final userDocRef = _firestore.collection('users').doc(uid);
    final collectionsMap = <String, List<Map<String, dynamic>>>{};

    for (final colName in collections) {
      try {
        final snapshot = await userDocRef.collection(colName).get();
        final docsList = snapshot.docs.map((doc) {
          final data = doc.data();
          data['id'] = doc.id;
          return data;
        }).toList();
        collectionsMap[colName] = docsList;
      } catch (e) {
        collectionsMap[colName] = [];
      }
    }

    exportData['collections'] = collectionsMap;

    return encryptBackup(data: exportData, password: password);
  }

  /// AES-256-CBC encrypts [data] (JSON-serialisable) with a key derived from [password].
  /// A fresh random IV is generated per backup and stored alongside the ciphertext.
  String encryptBackup({
    required Map<String, dynamic> data,
    required String password,
  }) {
    final key = _deriveKey(password);
    final iv = enc.IV.fromSecureRandom(16);
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
    final encryptedData = encrypter.encrypt(jsonEncode(data, toEncodable: _toEncodable), iv: iv);

    return jsonEncode({
      'iv': iv.base64,
      'ciphertext': encryptedData.base64,
    });
  }

  /// Firestore Timestamps are not JSON-encodable; store them as ISO-8601 strings.
  static Object? _toEncodable(Object? value) {
    if (value is Timestamp) return value.toDate().toIso8601String();
    if (value is DateTime) return value.toIso8601String();
    return value.toString();
  }

  /// Decrypts an AES-256 encrypted JSON backup string with the given password.
  Map<String, dynamic> decryptBackup({
    required String encryptedFileContent,
    required String password,
  }) {
    final payload = jsonDecode(encryptedFileContent) as Map<String, dynamic>;
    final ivBase64 = payload['iv'] as String;
    final ciphertextBase64 = payload['ciphertext'] as String;

    final key = _deriveKey(password);
    final iv = enc.IV.fromBase64(ivBase64);
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));

    final decrypted = encrypter.decrypt64(ciphertextBase64, iv: iv);
    return jsonDecode(decrypted) as Map<String, dynamic>;
  }

  /// Generates a preview of collection counts from a decrypted backup map.
  Map<String, int> previewBackupCounts(Map<String, dynamic> decryptedData) {
    final collectionsMap = decryptedData['collections'] as Map<String, dynamic>? ?? {};
    final counts = <String, int>{};
    for (final entry in collectionsMap.entries) {
      final list = entry.value as List<dynamic>? ?? [];
      counts[entry.key] = list.length;
    }
    return counts;
  }

  /// Saves backup file locally to temporary directory and returns the File.
  Future<File> saveBackupLocally({
    required String encryptedContent,
    String? fileName,
  }) async {
    final outputDir = await getTemporaryDirectory();
    final name = fileName ?? 'final_app_backup_${DateTime.now().millisecondsSinceEpoch}.enc';
    final file = File('${outputDir.path}/$name');
    await file.writeAsString(encryptedContent);
    return file;
  }

  /// Uploads backup file to Firebase Storage under `users/{uid}/backups/`.
  Future<String> uploadBackupToCloud({
    required String uid,
    required File backupFile,
    required String fileName,
  }) async {
    final ref = _storage.ref().child('users/$uid/backups/$fileName');
    await ref.putFile(backupFile);
    return await ref.getDownloadURL();
  }

  /// Restores data to Firestore with strategy: 'merge' or 'replace'.
  Future<void> restoreData({
    required String uid,
    required Map<String, dynamic> decryptedData,
    required bool replaceExisting,
  }) async {
    final userDocRef = _firestore.collection('users').doc(uid);
    final collectionsMap = decryptedData['collections'] as Map<String, dynamic>? ?? {};

    for (final entry in collectionsMap.entries) {
      final colName = entry.key;
      final docsList = entry.value as List<dynamic>? ?? [];
      final colRef = userDocRef.collection(colName);

      if (replaceExisting) {
        // Delete existing docs in collection first
        final existingSnap = await colRef.get();
        final batch = _firestore.batch();
        for (final doc in existingSnap.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }

      // Restore documents in batches
      var batch = _firestore.batch();
      int batchCount = 0;

      for (final docItem in docsList) {
        if (docItem is Map<String, dynamic>) {
          final id = docItem['id'] as String? ?? colRef.doc().id;
          final docRef = colRef.doc(id);
          final data = Map<String, dynamic>.from(docItem);
          data.remove('id');

          batch.set(docRef, data, SetOptions(merge: true));
          batchCount++;

          if (batchCount >= 400) {
            await batch.commit();
            batch = _firestore.batch();
            batchCount = 0;
          }
        }
      }

      if (batchCount > 0) {
        await batch.commit();
      }
    }
  }
}
