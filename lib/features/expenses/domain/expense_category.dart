enum ExpenseCategory {
  food('Food and drink'),
  transport('Transport'),
  lodging('Lodging'),
  activities('Activities'),
  shopping('Shopping'),
  other('Other');

  const ExpenseCategory(this.label);

  final String label;

  static ExpenseCategory fromName(String? name) {
    return ExpenseCategory.values.firstWhere(
      (category) => category.name == name,
      orElse: () => ExpenseCategory.other,
    );
  }
}
