class ConflictResolutionService {
  /// Resolves conflicts between a local item and a remote item using Last-Write-Wins (LWW).
  /// Returns the item with the most recent [updatedAt] timestamp.
  /// If timestamps are equal, remote takes precedence (or local).
  static Map<String, dynamic> resolveLastWriteWins({
    required Map<String, dynamic> localItem,
    required Map<String, dynamic> remoteItem,
  }) {
    final localUpdatedAt = _parseDateTime(localItem['updatedAt']);
    final remoteUpdatedAt = _parseDateTime(remoteItem['updatedAt']);

    if (localUpdatedAt.isAfter(remoteUpdatedAt)) {
      return localItem;
    } else {
      return remoteItem;
    }
  }

  /// Filters out soft-deleted items (where [deletedAt] is not null).
  static List<Map<String, dynamic>> filterActiveItems(List<Map<String, dynamic>> items) {
    return items.where((item) => !isDeleted(item)).toList();
  }

  /// Checks if an individual item is soft-deleted.
  static bool isDeleted(Map<String, dynamic> item) {
    final deletedAt = item['deletedAt'];
    return deletedAt != null;
  }

  static DateTime _parseDateTime(dynamic value) {
    if (value == null) return DateTime.fromMillisecondsSinceEpoch(0);
    if (value is DateTime) return value;
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.fromMillisecondsSinceEpoch(0);
    }
    // Handle Firestore Timestamp
    try {
      // ignore: avoid_dynamic_calls
      return value.toDate();
    } catch (_) {
      return DateTime.fromMillisecondsSinceEpoch(0);
    }
  }
}
