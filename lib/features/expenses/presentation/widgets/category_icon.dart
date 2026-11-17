import 'package:material_ui/material_ui.dart';

import '../../domain/expense_category.dart';

extension ExpenseCategoryIcon on ExpenseCategory {
  IconData get icon => switch (this) {
    ExpenseCategory.food => Icons.restaurant_outlined,
    ExpenseCategory.transport => Icons.train_outlined,
    ExpenseCategory.lodging => Icons.hotel_outlined,
    ExpenseCategory.activities => Icons.local_activity_outlined,
    ExpenseCategory.shopping => Icons.shopping_bag_outlined,
    ExpenseCategory.other => Icons.receipt_long_outlined,
  };
}
