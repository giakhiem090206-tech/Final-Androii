import 'package:firebase_auth/firebase_auth.dart';

/// Resolves the Firestore owner id for `users/{uid}/...` paths.
///
/// Uses [userId] when the caller passed one, otherwise the signed-in Firebase user. Previously
/// repositories silently fell back to a shared `guest_user` path, which the security rules reject
/// (permission-denied) and which would mix data between users.
String requireUid(String? userId) {
  final uid = (userId != null && userId.isNotEmpty) ? userId : FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) {
    throw StateError('You are signed out. Please sign in again.');
  }
  return uid;
}
