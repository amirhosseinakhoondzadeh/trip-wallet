import '../../../core/date/dates.dart';
import '../../../core/money/money.dart';
import '../domain/expense.dart';
import '../domain/expense_category.dart';

abstract final class ExpenseJson {
  static Map<String, dynamic> toJson(Expense expense) => {
    'id': expense.id,
    'trip_id': expense.tripId,
    'title': expense.title,
    'amount_minor': expense.amount.minorUnits,
    'currency': expense.amount.currencyCode,
    'date': Dates.toIso(expense.date),
    'category': expense.category.name,
    'note': expense.note,
  };

  static Expense fromJson(Map<String, dynamic> json) => Expense(
    id: json['id'] as String,
    tripId: json['trip_id'] as String,
    title: json['title'] as String,
    amount: Money(
      (json['amount_minor'] as num).toInt(),
      json['currency'] as String,
    ),
    date: Dates.parseIso(json['date'] as String),
    category: ExpenseCategory.fromName(json['category'] as String?),
    note: (json['note'] as String?) ?? '',
  );
}
