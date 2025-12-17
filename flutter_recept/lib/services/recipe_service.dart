import '../main.dart';
import '../models/recipe.dart';

class RecipeService {
  const RecipeService();

  Future<List<RecipeMatch>> fetchRecommendedRecipes() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      throw Exception('Пользователь не авторизован');
    }

    // 1. Получаем ингредиенты пользователя
    final userIngredientsResponse = await supabase
        .from('user_ingredients')
        .select('ingredient_id')
        .eq('user_id', user.id);

    final List<dynamic> userIngredientsData = userIngredientsResponse;

    final userIngredientIds = userIngredientsData
        .map((row) => (row as Map<String, dynamic>)['ingredient_id'] as int)
        .toSet();

    if (userIngredientIds.isEmpty) {
      return [];
    }

    // 2. Получаем все рецепты
    final recipesResponse = await supabase
        .from('recipes')
        .select(
          'id, title, description, instructions, cooking_time, image_url',
        );

    final List<dynamic> recipesData = recipesResponse;

    final recipes = recipesData
        .map((row) => Recipe.fromMap(row as Map<String, dynamic>))
        .toList();
    if (recipes.isEmpty) {
      return [];
    }

    final recipeIds = recipes.map((r) => r.id).toList();

    // 3. Получаем связи рецепт-ингредиент
    final recipeIngredientsResponse = await supabase
        .from('recipe_ingredients')
        .select('recipe_id, ingredient_id')
        .inFilter('recipe_id', recipeIds);

    final List<dynamic> recipeIngredientsData = recipeIngredientsResponse;

    final Map<int, List<int>> recipeToIngredients = {};
    for (final rawRow in recipeIngredientsData) {
      final row = rawRow as Map<String, dynamic>;
      final recipeId = row['recipe_id'] as int;
      final ingredientId = row['ingredient_id'] as int;
      recipeToIngredients.putIfAbsent(recipeId, () => []).add(ingredientId);
    }

    final List<RecipeMatch> matches = [];

    for (final recipe in recipes) {
      final ingredientIds = recipeToIngredients[recipe.id] ?? [];
      if (ingredientIds.isEmpty) continue;

      final total = ingredientIds.length;
      final matched = ingredientIds
          .where((id) => userIngredientIds.contains(id))
          .length;

      if (matched == 0) continue;

      matches.add(
        RecipeMatch(
          recipe: recipe,
          totalIngredients: total,
          matchedIngredients: matched,
        ),
      );
    }

    // Сортировка: сначала рецепты, где есть все ингредиенты, далее по убыванию процента совпадения
    matches.sort((a, b) {
      final byPercent = b.matchPercent.compareTo(a.matchPercent);
      if (byPercent != 0) return byPercent;
      return b.matchedIngredients.compareTo(a.matchedIngredients);
    });

    return matches;
  }

  Future<List<Recipe>> fetchFavoriteRecipes() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      throw Exception('Пользователь не авторизован');
    }

    final favoritesResponse = await supabase
        .from('favorites')
        .select('recipe_id')
        .eq('user_id', user.id);

    final List<dynamic> favoritesData = favoritesResponse;

    if (favoritesData.isEmpty) {
      return [];
    }

    final recipeIds = favoritesData
        .map((row) => (row as Map<String, dynamic>)['recipe_id'] as int)
        .toList();

    final recipesResponse = await supabase
        .from('recipes')
        .select('id, title, description, instructions, cooking_time, image_url')
        .inFilter('id', recipeIds);

    final List<dynamic> recipesData = recipesResponse;

    return recipesData
        .map((row) => Recipe.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<bool> isFavorite(int recipeId) async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      throw Exception('Пользователь не авторизован');
    }

    final response = await supabase.from('favorites').select('id').match({
      'user_id': user.id,
      'recipe_id': recipeId,
    });

    final List<dynamic> data = response;

    return data.isNotEmpty;
  }

  Future<void> toggleFavorite(int recipeId) async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      throw Exception('Пользователь не авторизован');
    }

    final isFav = await isFavorite(recipeId);

    if (isFav) {
      await supabase.from('favorites').delete().match({
        'user_id': user.id,
        'recipe_id': recipeId,
      });
    } else {
      await supabase.from('favorites').insert({
        'user_id': user.id,
        'recipe_id': recipeId,
      });
    }
  }

  Future<Recipe> fetchRecipeDetail(int recipeId) async {
    final response = await supabase
        .from('recipes')
        .select('id, title, description, instructions, cooking_time, image_url')
        .eq('id', recipeId)
        .maybeSingle();

    if (response == null) {
      throw Exception('Рецепт не найден');
    }

    return Recipe.fromMap(response);
  }

  Future<List<RecipeIngredient>> fetchRecipeIngredients(int recipeId) async {
    final response = await supabase
        .from('recipe_ingredients')
        .select(
          'recipe_id, ingredient_id, quantity, unit, ingredients (name, category)',
        )
        .eq('recipe_id', recipeId);

    final List<dynamic> data = response;

    return data
        .map((row) => RecipeIngredient.fromMap(row as Map<String, dynamic>))
        .toList();
  }
}
