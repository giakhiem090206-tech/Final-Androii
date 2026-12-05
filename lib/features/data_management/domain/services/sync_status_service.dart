import 'package:flutter_riverpod/flutter_riverpod.dart';

enum SyncStatusType {
  synced,
  pending,
  offline,
}

class SyncStatusState {
  final SyncStatusType type;
  final int pendingCount;
  final String message;

  const SyncStatusState({
    required this.type,
    this.pendingCount = 0,
    required this.message,
  });

  factory SyncStatusState.synced() => const SyncStatusState(
        type: SyncStatusType.synced,
        message: 'Synced',
      );

  factory SyncStatusState.pending(int count) => SyncStatusState(
        type: SyncStatusType.pending,
        pendingCount: count,
        message: count == 1 ? 'Pending 1 change' : 'Pending $count changes',
      );

  factory SyncStatusState.offline() => const SyncStatusState(
        type: SyncStatusType.offline,
        message: 'Offline',
      );
}

class SyncStatusNotifier extends StateNotifier<SyncStatusState> {
  SyncStatusNotifier() : super(SyncStatusState.synced());

  void setSynced() {
    state = SyncStatusState.synced();
  }

  void setPending(int count) {
    if (count <= 0) {
      setSynced();
    } else {
      state = SyncStatusState.pending(count);
    }
  }

  void setOffline() {
    state = SyncStatusState.offline();
  }
}

final syncStatusServiceProvider = StateNotifierProvider<SyncStatusNotifier, SyncStatusState>((ref) {
  return SyncStatusNotifier();
});
