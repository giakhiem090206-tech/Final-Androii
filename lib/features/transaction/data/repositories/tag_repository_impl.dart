import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/firebase/current_uid.dart';
import '../../domain/entities/tag_entity.dart';
import '../../domain/repositories/tag_repository.dart';
import '../models/tag_model.dart';

class TagRepositoryImpl implements TagRepository {
  final FirebaseFirestore _firestore;

  TagRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  String _getCollectionPath(String? userId) {
    return 'users/${requireUid(userId)}/tags';
  }

  @override
  Stream<List<TagEntity>> watchTags({String? userId}) {
    return _firestore
        .collection(_getCollectionPath(userId))
        .snapshots()
        .map((snapshot) => snapshot.docs.map<TagEntity>((doc) => TagModel.fromFirestore(doc)).toList());
  }

  @override
  Future<List<TagEntity>> getTags({String? userId}) async {
    final snapshot = await _firestore.collection(_getCollectionPath(userId)).get();
    return snapshot.docs.map<TagEntity>((doc) => TagModel.fromFirestore(doc)).toList();
  }

  @override
  Future<void> addTag(TagEntity tag, {String? userId}) async {
    final ref = _firestore.collection(_getCollectionPath(userId)).doc(tag.id.isNotEmpty ? tag.id : null);
    final model = TagModel.fromEntity(tag.copyWith(id: ref.id));
    await ref.set(model.toJson());
  }

  @override
  Future<void> updateTag(TagEntity tag, {String? userId}) async {
    final ref = _firestore.collection(_getCollectionPath(userId)).doc(tag.id);
    final model = TagModel.fromEntity(tag);
    await ref.update(model.toJson());
  }

  @override
  Future<void> archiveTag(String tagId, bool isArchived, {String? userId}) async {
    final ref = _firestore.collection(_getCollectionPath(userId)).doc(tagId);
    await ref.update({'isArchived': isArchived});
  }

  @override
  Future<void> deleteTag(String tagId, {String? userId}) async {
    final ref = _firestore.collection(_getCollectionPath(userId)).doc(tagId);
    await ref.delete();
  }
}
