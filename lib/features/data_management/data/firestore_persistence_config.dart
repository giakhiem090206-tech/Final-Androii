import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class FirestorePersistenceConfig {
  /// Enables Firestore offline persistence with unlimited cache size.
  /// F14 requirement: settings.persistenceEnabled = true.
  static void initializePersistence() {
    try {
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );
      debugPrint('Firestore offline persistence successfully enabled.');
    } catch (e) {
      debugPrint('Failed to enable Firestore persistence (may already be initialized): $e');
    }
  }
}
