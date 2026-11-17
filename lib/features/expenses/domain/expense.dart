import 'package:equatable/equatable.dart';

import '../../../core/money/money.dart';
import 'expense_category.dart';

class Expense extends Equatable {
  const Expense({
    required this.id,
    required this.tripId,
    required this.title,
    required this.amount,
    required this.date,
    required this.category,
    this.note = '',
  });

  final String id;
  final String tripId;
  final String title;

  /// What was paid, in the currency it was paid in.
  final Money amount;

  /// The calendar day of the payment.
  final DateTime date;
  final ExpenseCategory category;
  final String note;

  String get currencyCode => amount.currencyCode;

  Expense copyWith({
    String? title,
    Money? amount,
    DateTime? date,
    ExpenseCategory? category,
    String? note,
  }) {
    return Expense(
      id: id,
      tripId: tripId,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      category: category ?? this.category,
      note: note ?? this.note,
    );
  }

  @override
  List<Object?> get props => [id, tripId, title, amount, date, category, note];
}
