import '../main.dart';
import '../models/ingredient.dart';

class IngredientService {
  const IngredientService();

  Future<List<Ingredient>> fetchAllIngredients() async {
    final response =
        await supabase.from('ingredients').select('*').order('name');
    final List<dynamic> data = response;

    return data
        .map((row) => Ingredient.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<Set<int>> fetchUserIngredientIds() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      throw Exception('Пользователь не авторизован');
    }

    final response = await supabase
        .from('user_ingredients')
        .select('ingredient_id')
        .eq('user_id', user.id);

    final List<dynamic> data = response;

    return data
        .map((row) => (row as Map<String, dynamic>)['ingredient_id'] as int)
        .toSet();
  }

  Future<void> addUserIngredient(int ingredientId) async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      throw Exception('Пользователь не авторизован');
    }

    await supabase.from('user_ingredients').upsert({
      'user_id': user.id,
      'ingredient_id': ingredientId,
    });
  }

  Future<void> removeUserIngredient(int ingredientId) async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      throw Exception('Пользователь не авторизован');
    }

    await supabase
        .from('user_ingredients')
        .delete()
        .match({'user_id': user.id, 'ingredient_id': ingredientId});
  }
}


