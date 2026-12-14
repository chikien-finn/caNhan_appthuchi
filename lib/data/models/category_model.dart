enum TransactionType {
  income('income', 'Thu nhập'),
  expense('expense', 'Chi tiêu');

  final String value;
  final String label;
  const TransactionType(this.value, this.label);

  static TransactionType fromValue(String val) {
    return val == 'income' ? TransactionType.income : TransactionType.expense;
  }
}

class CategoryModel {
  final int? id;
  final String name;
  final TransactionType type;
  final int iconCode;
  final int colorValue;
  final bool isSystem;

  const CategoryModel({
    this.id,
    required this.name,
    required this.type,
    required this.iconCode,
    required this.colorValue,
    this.isSystem = false,
  });

  factory CategoryModel.fromMap(Map<String, Object?> map) {
    return CategoryModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      type: TransactionType.fromValue(map['type'] as String),
      iconCode: map['icon_code'] as int,
      colorValue: map['color_value'] as int,
      isSystem: (map['is_system'] as int? ?? 0) == 1,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'type': type.value,
      'icon_code': iconCode,
      'color_value': colorValue,
      'is_system': isSystem ? 1 : 0,
    };
  }
}
