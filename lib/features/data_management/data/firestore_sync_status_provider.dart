import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/providers/auth_providers.dart';
import '../domain/services/sync_status_service.dart';

/// Live sync status (F15) derived from Firestore snapshot metadata:
/// - documents with `hasPendingWrites` are local changes not yet acknowledged by the server
/// - `isFromCache` with nothing pending means we are reading the offline cache (no connection)
final firestoreSyncStatusProvider = StreamProvider<SyncStatusState>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid;
  if (uid == null) return Stream.value(SyncStatusState.synced());

  return FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('transactions')
      .snapshots(includeMetadataChanges: true)
      .map((snapshot) {
    final pending = snapshot.docs.where((d) => d.metadata.hasPendingWrites).length;
    if (pending > 0) return SyncStatusState.pending(pending);
    if (snapshot.metadata.isFromCache) return SyncStatusState.offline();
    return SyncStatusState.synced();
  });
});
