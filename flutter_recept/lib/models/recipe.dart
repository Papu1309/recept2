class Recipe {
  final int id;
  final String title;
  final String description;
  final String instructions;
  final int cookingTime; // в минутах
  final String? imageUrl;

  Recipe({
    required this.id,
    required this.title,
    required this.description,
    required this.instructions,
    required this.cookingTime,
    this.imageUrl,
  });

  factory Recipe.fromMap(Map<String, dynamic> map) {
    return Recipe(
      id: map['id'] as int,
      title: map['title'] as String,
      description: (map['description'] ?? '') as String,
      instructions: (map['instructions'] ?? '') as String,
      cookingTime: (map['cooking_time'] ?? 0) as int,
      imageUrl: map['image_url'] as String?,
    );
  }
}

class RecipeIngredient {
  final int recipeId;
  final int ingredientId;
  final String? ingredientName;
  final num? quantity;
  final String? unit;

  RecipeIngredient({
    required this.recipeId,
    required this.ingredientId,
    this.ingredientName,
    this.quantity,
    this.unit,
  });

  factory RecipeIngredient.fromMap(Map<String, dynamic> map) {
    final ingredient = map['ingredients'] as Map<String, dynamic>?;

    return RecipeIngredient(
      recipeId: map['recipe_id'] as int,
      ingredientId: map['ingredient_id'] as int,
      ingredientName: ingredient != null ? ingredient['name'] as String? : null,
      quantity: map['quantity'] as num?,
      unit: map['unit'] as String?,
    );
  }
}

/// Модель для отображения "подходящих" рецептов на основе ингредиентов пользователя.
class RecipeMatch {
  final Recipe recipe;
  final int totalIngredients;
  final int matchedIngredients;

  RecipeMatch({
    required this.recipe,
    required this.totalIngredients,
    required this.matchedIngredients,
  });

  double get matchPercent =>
      totalIngredients == 0 ? 0 : matchedIngredients / totalIngredients;
}


