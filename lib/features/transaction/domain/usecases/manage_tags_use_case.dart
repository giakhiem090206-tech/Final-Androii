import '../entities/tag_entity.dart';
import '../repositories/tag_repository.dart';

class ManageTagsUseCase {
  final TagRepository _repository;

  ManageTagsUseCase(this._repository);

  Stream<List<TagEntity>> watch({String? userId}) {
    return _repository.watchTags(userId: userId);
  }

  Future<List<TagEntity>> getTags({String? userId}) {
    return _repository.getTags(userId: userId);
  }

  Future<void> addTag(TagEntity tag, {String? userId}) {
    return _repository.addTag(tag, userId: userId);
  }

  Future<void> updateTag(TagEntity tag, {String? userId}) {
    return _repository.updateTag(tag, userId: userId);
  }

  Future<void> archiveTag(String tagId, bool isArchived, {String? userId}) {
    return _repository.archiveTag(tagId, isArchived, userId: userId);
  }

  Future<void> deleteTag(String tagId, {String? userId}) {
    return _repository.deleteTag(tagId, userId: userId);
  }
}
