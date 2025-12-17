import 'package:flutter/material.dart';

import '../../models/recipe.dart';
import '../../services/ingredient_service.dart';
import '../../services/recipe_service.dart';
import '../../widgets/snackbars.dart';

class RecipeDetailPage extends StatefulWidget {
  final int recipeId;
  final RecipeMatch? initialMatch;

  const RecipeDetailPage({
    super.key,
    required this.recipeId,
    this.initialMatch,
  });

  @override
  State<RecipeDetailPage> createState() => _RecipeDetailPageState();
}

class _RecipeDetailPageState extends State<RecipeDetailPage> {
  final _recipeService = const RecipeService();
  final _ingredientService = const IngredientService();

  bool _isLoading = true;
  bool _isFavorite = false;
  bool _isFavoriteLoading = true;
  Recipe? _recipe;
  List<RecipeIngredient> _ingredients = [];
  Set<int> _userIngredientIds = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _isFavoriteLoading = true;
    });

    try {
      final recipeFuture = _recipeService.fetchRecipeDetail(widget.recipeId);
      final ingredientsFuture =
          _recipeService.fetchRecipeIngredients(widget.recipeId);
      final userIngredientsFuture = _ingredientService.fetchUserIngredientIds();

      final results = await Future.wait([
        recipeFuture,
        ingredientsFuture,
        userIngredientsFuture,
      ]);

      final isFav = await _recipeService.isFavorite(widget.recipeId);

      if (!mounted) return;

      setState(() {
        _recipe = results[0] as Recipe;
        _ingredients = results[1] as List<RecipeIngredient>;
        _userIngredientIds = results[2] as Set<int>;
        _isLoading = false;
        _isFavorite = isFav;
        _isFavoriteLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isFavoriteLoading = false;
      });
      showErrorSnackBar(
        context,
        'Не удалось загрузить рецепт. Попробуйте ещё раз.',
      );
    }
  }

  Future<void> _toggleFavorite() async {
    if (_isFavoriteLoading) return;

    setState(() {
      _isFavoriteLoading = true;
    });

    try {
      await _recipeService.toggleFavorite(widget.recipeId);

      if (!mounted) return;
      setState(() {
        _isFavorite = !_isFavorite;
        _isFavoriteLoading = false;
      });

      if (_isFavorite) {
        showSuccessSnackBar(context, 'Рецепт добавлен в избранное.');
      } else {
        showSuccessSnackBar(context, 'Рецепт удалён из избранного.');
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isFavoriteLoading = false;
      });
      showErrorSnackBar(
        context,
        'Не удалось обновить избранное. Попробуйте ещё раз.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final recipe = _recipe ?? widget.initialMatch?.recipe;

    return Scaffold(
      appBar: AppBar(
        title: Text(recipe?.title ?? 'Рецепт'),
        actions: [
          if (recipe != null)
            IconButton(
              icon: Icon(
                _isFavorite ? Icons.favorite : Icons.favorite_border,
                color: _isFavorite ? Colors.red : null,
              ),
              onPressed: _isFavoriteLoading ? null : _toggleFavorite,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : recipe == null
              ? const Center(child: Text('Рецепт не найден'))
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (recipe.imageUrl != null &&
                          recipe.imageUrl!.isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: AspectRatio(
                            aspectRatio: 16 / 9,
                            child: Image.network(
                              recipe.imageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, _, __) => Container(
                                color: Colors.grey.shade200,
                                alignment: Alignment.center,
                                child:
                                    const Icon(Icons.image_not_supported_outlined),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
                      Text(
                        recipe.title,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.timer, size: 18),
                          const SizedBox(width: 4),
                          Text('${recipe.cookingTime} мин'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (recipe.description.isNotEmpty) ...[
                        Text(
                          recipe.description,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (_ingredients.isNotEmpty) ...[
                        Text(
                          'Ингредиенты',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        ..._ingredients.map(
                          (ri) => Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('• '),
                              Expanded(
                                child: Text(
                                  _formatIngredientLine(ri),
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (_ingredients.isNotEmpty) ...[
                        Text(
                          'Что нужно докупить',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        ..._ingredients
                            .where(
                              (ri) =>
                                  !_userIngredientIds.contains(ri.ingredientId),
                            )
                            .map(
                              (ri) => Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('• '),
                                  Expanded(
                                    child: Text(
                                      ri.ingredientName ?? 'Ингредиент #${ri.ingredientId}',
                                      style:
                                          Theme.of(context).textTheme.bodyMedium,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        if (_ingredients.every(
                          (ri) => _userIngredientIds.contains(ri.ingredientId),
                        ))
                          Text(
                            'Все ингредиенты уже есть у вас дома!',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: Colors.green.shade700),
                          ),
                        const SizedBox(height: 16),
                      ],
                      Text(
                        'Пошаговое приготовление',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      ..._buildInstructionSteps(recipe.instructions),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
    );
  }

  String _formatIngredientLine(RecipeIngredient ri) {
    final name = ri.ingredientName ?? 'Ингредиент #${ri.ingredientId}';
    final qty = ri.quantity;
    final unit = ri.unit?.trim();

    if (qty == null) return name;
    if (unit == null || unit.isEmpty) return '$name — $qty';
    return '$name — $qty $unit';
  }

  List<Widget> _buildInstructionSteps(String instructions) {
    final lines = instructions
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    if (lines.isEmpty) {
      return [
        Text(
          'Инструкция по приготовлению пока не заполнена.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ];
    }

    return [
      for (var i = 0; i < lines.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${i + 1}. '),
              Expanded(
                child: Text(
                  lines[i],
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
    ];
  }
}


