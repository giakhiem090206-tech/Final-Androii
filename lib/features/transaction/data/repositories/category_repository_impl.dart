import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/firebase/current_uid.dart';
import '../../domain/entities/category_entity.dart';
import '../../domain/entities/transaction_type.dart';
import '../../domain/repositories/category_repository.dart';
import '../models/category_model.dart';

class CategoryRepositoryImpl implements CategoryRepository {
  final FirebaseFirestore _firestore;

  CategoryRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  String _getCollectionPath(String? userId) {
    return 'users/${requireUid(userId)}/categories';
  }

  @override
  Stream<List<CategoryEntity>> watchCategories({String? userId}) {
    return _firestore
        .collection(_getCollectionPath(userId))
        .snapshots()
        .map((snapshot) => snapshot.docs.map<CategoryEntity>((doc) => CategoryModel.fromFirestore(doc)).toList());
  }

  @override
  Future<List<CategoryEntity>> getCategories({String? userId}) async {
    final snapshot = await _firestore.collection(_getCollectionPath(userId)).get();
    return snapshot.docs.map<CategoryEntity>((doc) => CategoryModel.fromFirestore(doc)).toList();
  }

  @override
  Future<void> addCategory(CategoryEntity category, {String? userId}) async {
    final ref = _firestore.collection(_getCollectionPath(userId)).doc(category.id.isNotEmpty ? category.id : null);
    final model = CategoryModel.fromEntity(category.copyWith(id: ref.id));
    await ref.set(model.toJson());
  }

  @override
  Future<void> updateCategory(CategoryEntity category, {String? userId}) async {
    final ref = _firestore.collection(_getCollectionPath(userId)).doc(category.id);
    final model = CategoryModel.fromEntity(category);
    await ref.update(model.toJson());
  }

  @override
  Future<void> archiveCategory(String categoryId, bool isArchived, {String? userId}) async {
    final ref = _firestore.collection(_getCollectionPath(userId)).doc(categoryId);
    await ref.update({'isArchived': isArchived});
  }

  @override
  Future<void> deleteCategory(String categoryId, {String? userId}) async {
    final ref = _firestore.collection(_getCollectionPath(userId)).doc(categoryId);
    await ref.delete();
  }

  @override
  Future<void> ensureDefaultCategories({String? userId, String locale = 'vi'}) async {
    final collectionRef = _firestore.collection(_getCollectionPath(userId));
    final snapshot = await collectionRef.limit(1).get();
    if (snapshot.docs.isNotEmpty) return; // Already initialized

    final isVi = locale.startsWith('vi');

    final defaults = [
      CategoryModel(
        id: 'food',
        name: isVi ? 'Ăn uống' : 'Food & Dining',
        icon: 'restaurant',
        color: '#FF5722',
        type: TransactionType.expense,
        isDefault: true,
      ),
      CategoryModel(
        id: 'transport',
        name: isVi ? 'Di chuyển' : 'Transport',
        icon: 'directions_car',
        color: '#2196F3',
        type: TransactionType.expense,
        isDefault: true,
      ),
      CategoryModel(
        id: 'shopping',
        name: isVi ? 'Mua sắm' : 'Shopping',
        icon: 'shopping_bag',
        color: '#9C27B0',
        type: TransactionType.expense,
        isDefault: true,
      ),
      CategoryModel(
        id: 'bills',
        name: isVi ? 'Hóa đơn & Tiện ích' : 'Bills & Utilities',
        icon: 'receipt_long',
        color: '#FF9800',
        type: TransactionType.expense,
        isDefault: true,
      ),
      CategoryModel(
        id: 'entertainment',
        name: isVi ? 'Giải trí' : 'Entertainment',
        icon: 'sports_esports',
        color: '#E91E63',
        type: TransactionType.expense,
        isDefault: true,
      ),
      CategoryModel(
        id: 'health',
        name: isVi ? 'Sức khỏe' : 'Health',
        icon: 'medical_services',
        color: '#4CAF50',
        type: TransactionType.expense,
        isDefault: true,
      ),
      CategoryModel(
        id: 'education',
        name: isVi ? 'Giáo dục' : 'Education',
        icon: 'school',
        color: '#00BCD4',
        type: TransactionType.expense,
        isDefault: true,
      ),
      CategoryModel(
        id: 'salary',
        name: isVi ? 'Lương' : 'Salary',
        icon: 'payments',
        color: '#8BC34A',
        type: TransactionType.income,
        isDefault: true,
      ),
      CategoryModel(
        id: 'bonus',
        name: isVi ? 'Thưởng' : 'Bonus',
        icon: 'card_giftcard',
        color: '#CDDC39',
        type: TransactionType.income,
        isDefault: true,
      ),
      CategoryModel(
        id: 'other_income',
        name: isVi ? 'Thu nhập khác' : 'Other Income',
        icon: 'attach_money',
        color: '#3F51B5',
        type: TransactionType.income,
        isDefault: true,
      ),
    ];

    final batch = _firestore.batch();
    for (final cat in defaults) {
      final docRef = collectionRef.doc(cat.id);
      batch.set(docRef, cat.toJson());
    }
    await batch.commit();
  }
}
