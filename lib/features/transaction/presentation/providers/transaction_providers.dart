import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../features/auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/category_repository_impl.dart';
import '../../data/repositories/tag_repository_impl.dart';
import '../../data/repositories/transaction_repository_impl.dart';
import '../../domain/repositories/category_repository.dart';
import '../../domain/repositories/tag_repository.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/usecases/add_transaction_use_case.dart';
import '../../domain/usecases/get_transactions_use_case.dart';
import '../../domain/usecases/manage_categories_use_case.dart';
import '../../domain/usecases/manage_tags_use_case.dart';
import '../../domain/usecases/repeat_last_transaction_use_case.dart';
import '../../domain/usecases/suggest_category_use_case.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/entities/category_entity.dart';
import '../../domain/entities/tag_entity.dart';
import '../../domain/entities/transaction_type.dart';

// Repositories
final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepositoryImpl();
});

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  return CategoryRepositoryImpl();
});

final tagRepositoryProvider = Provider<TagRepository>((ref) {
  return TagRepositoryImpl();
});

// Use Cases
final addTransactionUseCaseProvider = Provider<AddTransactionUseCase>((ref) {
  return AddTransactionUseCase(ref.watch(transactionRepositoryProvider));
});

final getTransactionsUseCaseProvider = Provider<GetTransactionsUseCase>((ref) {
  return GetTransactionsUseCase(ref.watch(transactionRepositoryProvider));
});

final suggestCategoryUseCaseProvider = Provider<SuggestCategoryUseCase>((ref) {
  return SuggestCategoryUseCase();
});

final manageCategoriesUseCaseProvider = Provider<ManageCategoriesUseCase>((ref) {
  return ManageCategoriesUseCase(ref.watch(categoryRepositoryProvider));
});

final manageTagsUseCaseProvider = Provider<ManageTagsUseCase>((ref) {
  return ManageTagsUseCase(ref.watch(tagRepositoryProvider));
});

final repeatLastTransactionUseCaseProvider = Provider<RepeatLastTransactionUseCase>((ref) {
  return RepeatLastTransactionUseCase(ref.watch(transactionRepositoryProvider));
});

// Streams
final transactionsStreamProvider = StreamProvider<List<TransactionEntity>>((ref) {
  final user = ref.watch(currentUserProvider);
  final useCase = ref.watch(getTransactionsUseCaseProvider);
  return useCase.watch(userId: user?.uid);
});

final categoriesStreamProvider = StreamProvider<List<CategoryEntity>>((ref) {
  final user = ref.watch(currentUserProvider);
  final manageCategories = ref.watch(manageCategoriesUseCaseProvider);
  if (user == null) return Stream.value(const <CategoryEntity>[]);
  // Seed default categories on first login; a failure here must not break the stream.
  manageCategories.ensureDefaults(userId: user.uid).catchError((Object _) {});
  return manageCategories.watch(userId: user.uid);
});

final tagsStreamProvider = StreamProvider<List<TagEntity>>((ref) {
  final user = ref.watch(currentUserProvider);
  final manageTags = ref.watch(manageTagsUseCaseProvider);
  return manageTags.watch(userId: user?.uid);
});

// Filter State Classes & Providers
class TransactionFilterState {
  final String searchQuery;
  final TransactionType? typeFilter;
  final String? categoryIdFilter;
  final List<String> tagIdFilters;
  final DateTimeRangeFilter? dateRangeFilter;
  final double? minAmount;
  final double? maxAmount;

  const TransactionFilterState({
    this.searchQuery = '',
    this.typeFilter,
    this.categoryIdFilter,
    this.tagIdFilters = const [],
    this.dateRangeFilter,
    this.minAmount,
    this.maxAmount,
  });

  TransactionFilterState copyWith({
    String? searchQuery,
    TransactionType? typeFilter,
    bool clearTypeFilter = false,
    String? categoryIdFilter,
    bool clearCategoryFilter = false,
    List<String>? tagIdFilters,
    DateTimeRangeFilter? dateRangeFilter,
    bool clearDateFilter = false,
    double? minAmount,
    double? maxAmount,
  }) {
    return TransactionFilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      typeFilter: clearTypeFilter ? null : (typeFilter ?? this.typeFilter),
      categoryIdFilter: clearCategoryFilter ? null : (categoryIdFilter ?? this.categoryIdFilter),
      tagIdFilters: tagIdFilters ?? this.tagIdFilters,
      dateRangeFilter: clearDateFilter ? null : (dateRangeFilter ?? this.dateRangeFilter),
      minAmount: minAmount ?? this.minAmount,
      maxAmount: maxAmount ?? this.maxAmount,
    );
  }
}

class DateTimeRangeFilter {
  final DateTime startDate;
  final DateTime endDate;

  const DateTimeRangeFilter({required this.startDate, required this.endDate});
}

class TransactionFilterNotifier extends StateNotifier<TransactionFilterState> {
  TransactionFilterNotifier() : super(const TransactionFilterState());

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setTypeFilter(TransactionType? type) {
    state = state.copyWith(typeFilter: type, clearTypeFilter: type == null);
  }

  void setCategoryFilter(String? categoryId) {
    state = state.copyWith(categoryIdFilter: categoryId, clearCategoryFilter: categoryId == null);
  }

  void setTagFilters(List<String> tagIds) {
    state = state.copyWith(tagIdFilters: tagIds);
  }

  void setDateRange(DateTimeRangeFilter? range) {
    state = state.copyWith(dateRangeFilter: range, clearDateFilter: range == null);
  }

  void setAmountRange(double? min, double? max) {
    state = state.copyWith(minAmount: min, maxAmount: max);
  }

  void clearFilters() {
    state = const TransactionFilterState();
  }
}

final transactionFilterProvider = StateNotifierProvider<TransactionFilterNotifier, TransactionFilterState>((ref) {
  return TransactionFilterNotifier();
});

final filteredTransactionsProvider = Provider<List<TransactionEntity>>((ref) {
  final transactionsAsync = ref.watch(transactionsStreamProvider);
  final filter = ref.watch(transactionFilterProvider);

  return transactionsAsync.maybeWhen(
    data: (transactions) {
      return transactions.where((tx) {
        // Search query filter (matches title, note, payee)
        if (filter.searchQuery.isNotEmpty) {
          final q = filter.searchQuery.toLowerCase();
          final titleMatch = tx.title.toLowerCase().contains(q);
          final noteMatch = tx.note?.toLowerCase().contains(q) ?? false;
          final payeeMatch = tx.payee?.toLowerCase().contains(q) ?? false;
          if (!titleMatch && !noteMatch && !payeeMatch) return false;
        }

        // Type filter
        if (filter.typeFilter != null && tx.type != filter.typeFilter) {
          return false;
        }

        // Category filter
        if (filter.categoryIdFilter != null && tx.categoryId != filter.categoryIdFilter) {
          return false;
        }

        // Tag filter (transaction must contain all selected tag filters or any - let's do any or all. Any is common)
        if (filter.tagIdFilters.isNotEmpty) {
          final hasAnyTag = filter.tagIdFilters.any((tagId) => tx.tagIds.contains(tagId));
          if (!hasAnyTag) return false;
        }

        // Date range filter
        if (filter.dateRangeFilter != null) {
          if (tx.date.isBefore(filter.dateRangeFilter!.startDate) ||
              tx.date.isAfter(filter.dateRangeFilter!.endDate.add(const Duration(days: 1)))) {
            return false;
          }
        }

        // Amount range filter
        final amountMajor = tx.amountMinor / 100.0;
        if (filter.minAmount != null && amountMajor < filter.minAmount!) return false;
        if (filter.maxAmount != null && amountMajor > filter.maxAmount!) return false;

        return true;
      }).toList();
    },
    orElse: () => [],
  );
});
