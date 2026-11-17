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

  /// The colour of the category's icon and its soft background.
  Color colorFor(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return switch (this) {
      ExpenseCategory.food =>
        dark ? const Color(0xFFFFB27A) : const Color(0xFFD9611E),
      ExpenseCategory.transport =>
        dark ? const Color(0xFF8DB8FF) : const Color(0xFF2F64C8),
      ExpenseCategory.lodging =>
        dark ? const Color(0xFFC9A2FF) : const Color(0xFF7446C4),
      ExpenseCategory.activities =>
        dark ? const Color(0xFF7FDBA6) : const Color(0xFF23885A),
      ExpenseCategory.shopping =>
        dark ? const Color(0xFFFF9EC3) : const Color(0xFFC2397A),
      ExpenseCategory.other =>
        dark ? const Color(0xFFB8C2D1) : const Color(0xFF5B6678),
    };
  }
}
