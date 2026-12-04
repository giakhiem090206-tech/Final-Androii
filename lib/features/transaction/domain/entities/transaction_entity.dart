import 'transaction_type.dart';
import 'transaction_source.dart';

class TransactionEntity {
  final String id;
  final String title;
  final int amountMinor; // Amount in minor units (e.g. cents or VND standard unit)
  final String currency;
  final String categoryId;
  final String? subcategoryId;
  final List<String> tagIds;
  final bool isHidden;
  final TransactionSource source;
  final TransactionType type;
  final DateTime date;
  final String? note;
  final String? payee;

  const TransactionEntity({
    required this.id,
    required this.title,
    required this.amountMinor,
    this.currency = 'VND',
    required this.categoryId,
    this.subcategoryId,
    this.tagIds = const [],
    this.isHidden = false,
    this.source = TransactionSource.manual,
    required this.type,
    required this.date,
    this.note,
    this.payee,
  });

  TransactionEntity copyWith({
    String? id,
    String? title,
    int? amountMinor,
    String? currency,
    String? categoryId,
    String? subcategoryId,
    List<String>? tagIds,
    bool? isHidden,
    TransactionSource? source,
    TransactionType? type,
    DateTime? date,
    String? note,
    String? payee,
  }) {
    return TransactionEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      amountMinor: amountMinor ?? this.amountMinor,
      currency: currency ?? this.currency,
      categoryId: categoryId ?? this.categoryId,
      subcategoryId: subcategoryId ?? this.subcategoryId,
      tagIds: tagIds ?? this.tagIds,
      isHidden: isHidden ?? this.isHidden,
      source: source ?? this.source,
      type: type ?? this.type,
      date: date ?? this.date,
      note: note ?? this.note,
      payee: payee ?? this.payee,
    );
  }
}
