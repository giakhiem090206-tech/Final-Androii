import '../entities/category_entity.dart';
import '../repositories/category_repository.dart';

class ManageCategoriesUseCase {
  final CategoryRepository _repository;

  ManageCategoriesUseCase(this._repository);

  Stream<List<CategoryEntity>> watch({String? userId}) {
    return _repository.watchCategories(userId: userId);
  }

  Future<List<CategoryEntity>> getCategories({String? userId}) {
    return _repository.getCategories(userId: userId);
  }

  Future<void> addCategory(CategoryEntity category, {String? userId}) {
    return _repository.addCategory(category, userId: userId);
  }

  Future<void> updateCategory(CategoryEntity category, {String? userId}) {
    return _repository.updateCategory(category, userId: userId);
  }

  Future<void> archiveCategory(String categoryId, bool isArchived, {String? userId}) {
    return _repository.archiveCategory(categoryId, isArchived, userId: userId);
  }

  Future<void> deleteCategory(String categoryId, {String? userId}) {
    return _repository.deleteCategory(categoryId, userId: userId);
  }

  Future<void> ensureDefaults({String? userId, String locale = 'vi'}) {
    return _repository.ensureDefaultCategories(userId: userId, locale: locale);
  }
}
