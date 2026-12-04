import '../entities/tag_entity.dart';

abstract class TagRepository {
  Stream<List<TagEntity>> watchTags({String? userId});
  Future<List<TagEntity>> getTags({String? userId});
  Future<void> addTag(TagEntity tag, {String? userId});
  Future<void> updateTag(TagEntity tag, {String? userId});
  Future<void> archiveTag(String tagId, bool isArchived, {String? userId});
  Future<void> deleteTag(String tagId, {String? userId});
}
