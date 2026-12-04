import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/firestore_sync_status_provider.dart';
import '../../domain/services/sync_status_service.dart';

class SyncIndicatorWidget extends ConsumerWidget {
  const SyncIndicatorWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncStatus = ref.watch(firestoreSyncStatusProvider).valueOrNull ?? SyncStatusState.synced();

    Color badgeColor;
    IconData iconData;

    switch (syncStatus.type) {
      case SyncStatusType.synced:
        badgeColor = Colors.green;
        iconData = Icons.cloud_done;
        break;
      case SyncStatusType.pending:
        badgeColor = Colors.orange;
        iconData = Icons.cloud_sync;
        break;
      case SyncStatusType.offline:
        badgeColor = Colors.redAccent;
        iconData = Icons.cloud_off;
        break;
    }

    return Tooltip(
      message: syncStatus.message,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: badgeColor.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: badgeColor.withOpacity(0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(iconData, size: 16, color: badgeColor),
            const SizedBox(width: 6),
            Text(
              syncStatus.message,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: badgeColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
