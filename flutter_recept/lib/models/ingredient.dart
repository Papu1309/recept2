class Ingredient {
  final int id;
  final String name;
  final String? category;

  Ingredient({
    required this.id,
    required this.name,
    this.category,
  });

  factory Ingredient.fromMap(Map<String, dynamic> map) {
    return Ingredient(
      id: map['id'] as int,
      name: map['name'] as String,
      category: map['category'] as String?,
    );
  }
}


