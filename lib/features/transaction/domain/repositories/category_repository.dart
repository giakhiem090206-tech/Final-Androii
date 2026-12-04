import '../entities/category_entity.dart';

abstract class CategoryRepository {
  Stream<List<CategoryEntity>> watchCategories({String? userId});
  Future<List<CategoryEntity>> getCategories({String? userId});
  Future<void> addCategory(CategoryEntity category, {String? userId});
  Future<void> updateCategory(CategoryEntity category, {String? userId});
  Future<void> archiveCategory(String categoryId, bool isArchived, {String? userId});
  Future<void> deleteCategory(String categoryId, {String? userId});
  Future<void> ensureDefaultCategories({String? userId, String locale = 'vi'});
}
