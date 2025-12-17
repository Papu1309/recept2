import 'package:flutter/material.dart';

import '../../models/ingredient.dart';
import '../../models/recipe.dart';
import '../../services/ingredient_service.dart';
import '../../services/recipe_service.dart';
import '../../widgets/recipe_card.dart';
import '../../widgets/snackbars.dart';
import '../recipes/recipe_detail_page.dart';

class FridgePage extends StatefulWidget {
  final void Function(List<RecipeMatch> matches)? onMatchesUpdated;

  const FridgePage({super.key, this.onMatchesUpdated});

  @override
  State<FridgePage> createState() => _FridgePageState();
}

class _FridgePageState extends State<FridgePage> {
  final _ingredientService = const IngredientService();
  final _recipeService = const RecipeService();
  final _searchController = TextEditingController();

  List<Ingredient> _allIngredients = [];
  Set<int> _userIngredientIds = {};
  List<RecipeMatch> _matches = [];

  bool _isLoadingIngredients = true;
  bool _isUpdatingIngredients = false;
  bool _isGeneratingRecipes = false;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoadingIngredients = true;
    });

    try {
      final ingredients = await _ingredientService.fetchAllIngredients();
      final userIngredientIds =
          await _ingredientService.fetchUserIngredientIds();

      if (!mounted) return;
      setState(() {
        _allIngredients = ingredients;
        _userIngredientIds = userIngredientIds;
        _isLoadingIngredients = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingIngredients = false;
      });
      showErrorSnackBar(
        context,
        'Не удалось загрузить список продуктов. Проверьте подключение к интернету.',
      );
    }
  }

  Future<void> _toggleIngredient(Ingredient ingredient) async {
    setState(() {
      _isUpdatingIngredients = true;
    });

    try {
      final alreadySelected = _userIngredientIds.contains(ingredient.id);

      if (alreadySelected) {
        await _ingredientService.removeUserIngredient(ingredient.id);
      } else {
        await _ingredientService.addUserIngredient(ingredient.id);
      }

      if (!mounted) return;
      setState(() {
        if (alreadySelected) {
          _userIngredientIds.remove(ingredient.id);
        } else {
          _userIngredientIds.add(ingredient.id);
        }
      });
    } catch (_) {
      if (!mounted) return;
      showErrorSnackBar(
        context,
        'Не удалось обновить список продуктов. Попробуйте ещё раз.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingIngredients = false;
        });
      }
    }
  }

  Future<void> _generateRecipes() async {
    setState(() {
      _isGeneratingRecipes = true;
    });

    try {
      final matches = await _recipeService.fetchRecommendedRecipes();

      if (!mounted) return;
      setState(() {
        _matches = matches;
      });

      widget.onMatchesUpdated?.call(matches);

      if (matches.isEmpty) {
        showErrorSnackBar(
          context,
          'По текущим продуктам не найдено рецептов. Добавьте больше ингредиентов.',
        );
      }
    } catch (_) {
      if (!mounted) return;
      showErrorSnackBar(
        context,
        'Не удалось получить список рецептов. Попробуйте ещё раз.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isGeneratingRecipes = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filteredIngredients = _allIngredients.where((ingredient) {
      if (query.isEmpty) return true;
      return ingredient.name.toLowerCase().contains(query);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Мой холодильник',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Добавьте продукты, которые у вас есть — мы подскажем, что приготовить.',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: Colors.grey.shade700),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'Поиск продуктов',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _allIngredients
                    .where(
                      (i) => _userIngredientIds.contains(i.id),
                    )
                    .map(
                      (i) => InputChip(
                        label: Text(i.name),
                        onDeleted: _isUpdatingIngredients
                            ? null
                            : () => _toggleIngredient(i),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isGeneratingRecipes ? null : _generateRecipes,
                  icon: _isGeneratingRecipes
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Icon(Icons.restaurant_menu),
                  label: const Text('Что приготовить?'),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _isLoadingIngredients
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _loadInitialData,
                  child: ListView(
                    children: [
                      if (filteredIngredients.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: Text(
                            'Добавить продукты',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                      if (filteredIngredients.isNotEmpty)
                        SizedBox(
                          height: 80,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: filteredIngredients.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, index) {
                              final ingredient = filteredIngredients[index];
                              final selected =
                                  _userIngredientIds.contains(ingredient.id);
                              return FilterChip(
                                label: Text(ingredient.name),
                                selected: selected,
                                onSelected: _isUpdatingIngredients
                                    ? null
                                    : (_) => _toggleIngredient(ingredient),
                              );
                            },
                          ),
                        ),
                      if (_matches.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                          child: Text(
                            'Подходящие рецепты',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ..._matches.map(
                        (match) => RecipeCard(
                          match: match,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => RecipeDetailPage(
                                  recipeId: match.recipe.id,
                                  initialMatch: match,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}


