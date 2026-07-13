enum GroupCategory {
  trip('trip', 'Trip'),
  home('home', 'Home'),
  couple('couple', 'Couple'),
  other('other', 'Other');

  const GroupCategory(this.databaseValue, this.label);

  final String databaseValue;
  final String label;
}

class GroupModel {
  const GroupModel({
    required this.id,
    required this.name,
    required this.category,
    required this.currencyCode,
    required this.simplifyDebts,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final GroupCategory category;
  final String currencyCode;
  final bool simplifyDebts;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory GroupModel.fromJson(Map<String, dynamic> json) {
    return GroupModel(
      id: json['id'] as String,
      name: json['name'] as String,
      category: GroupCategory.values.firstWhere(
        (category) => category.databaseValue == json['category'],
        orElse: () => GroupCategory.other,
      ),
      currencyCode: json['currency_code'] as String,
      simplifyDebts: json['simplify_debts'] as bool? ?? true,
      createdBy: json['created_by'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }
}
