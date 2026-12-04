import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/user_settings_entity.dart';

class SettingsRepository {
  final FirebaseFirestore _firestore;

  SettingsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  String _getDocumentPath(String userId) {
    return 'users/$userId/settings/preferences';
  }

  Future<UserSettingsEntity> getSettings(String userId) async {
    try {
      final doc = await _firestore.doc(_getDocumentPath(userId)).get();
      if (doc.exists && doc.data() != null) {
        return UserSettingsEntity.fromJson(doc.data()!);
      }
    } catch (_) {}
    return const UserSettingsEntity();
  }

  Future<void> saveSettings(String userId, UserSettingsEntity settings) async {
    // Not signed in yet: settings are still applied locally (theme/locale providers), just not synced.
    if (userId.isEmpty || userId == 'guest_user') return;
    // Don't await the server ack (would block while offline); the local cache is updated immediately.
    _firestore
        .doc(_getDocumentPath(userId))
        .set(settings.toJson(), SetOptions(merge: true))
        .catchError((Object _) {});
  }

  Stream<UserSettingsEntity> watchSettings(String userId) {
    return _firestore.doc(_getDocumentPath(userId)).snapshots().map((doc) {
      if (doc.exists && doc.data() != null) {
        return UserSettingsEntity.fromJson(doc.data()!);
      }
      return const UserSettingsEntity();
    });
  }
}
