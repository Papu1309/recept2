import 'dart:math';

import 'package:flutter/material.dart';

import '../../models/recipe.dart';
import '../../services/auth_service.dart';
import '../../services/recipe_service.dart';
import '../../widgets/snackbars.dart';
import '../auth/login_page.dart';
import '../favorites/favorites_page.dart';
import '../fridge/fridge_page.dart';
import '../profile/profile_page.dart';
import '../recipes/recipe_detail_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _authService = const AuthService();
  final _recipeService = const RecipeService();

  int _currentIndex = 0;
  List<RecipeMatch> _lastMatches = [];
  bool _isLoadingRandom = false;

  void _onTabSelected(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  Future<void> _logout() async {
    try {
      await _authService.signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (route) => false,
      );
    } on AuthFriendlyException catch (e) {
      if (!mounted) return;
      showErrorSnackBar(context, e.message);
    } catch (_) {
      if (!mounted) return;
      showErrorSnackBar(context, 'Не удалось выйти из аккаунта.');
    }
  }

  Future<void> _generateRandomRecipeOfTheDay() async {
    setState(() {
      _isLoadingRandom = true;
    });

    try {
      // Если уже есть список последнего подбора, используем его,
      // иначе запрашиваем рекомендованные рецепты
      List<RecipeMatch> matches = _lastMatches;
      if (matches.isEmpty) {
        matches = await _recipeService.fetchRecommendedRecipes();
      }

      if (!mounted) return;

      if (matches.isEmpty) {
        showErrorSnackBar(
          context,
          'Сначала добавьте продукты в холодильник и нажмите "Что приготовить?".',
        );
        return;
      }

      final random = Random();
      final index = random.nextInt(matches.length);
      final match = matches[index];

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => RecipeDetailPage(
            recipeId: match.recipe.id,
            initialMatch: match,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      showErrorSnackBar(
        context,
        'Не удалось получить рецепт дня. Попробуйте ещё раз.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingRandom = false;
        });
      }
    }
  }

  void _updateMatchesFromFridge(List<RecipeMatch> matches) {
    setState(() {
      _lastMatches = matches;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      FridgePage(onMatchesUpdated: _updateMatchesFromFridge),
      const FavoritesPage(),
      ProfilePage(onLogout: _logout),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('РецептДня'),
        actions: [
          IconButton(
            onPressed:
                _isLoadingRandom ? null : () => _generateRandomRecipeOfTheDay(),
            icon: _isLoadingRandom
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_awesome),
            tooltip: 'Случайный рецепт дня',
          ),
        ],
      ),
      body: pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabSelected,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.kitchen),
            label: 'Холодильник',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.favorite),
            label: 'Избранное',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Профиль',
          ),
        ],
      ),
    );
  }
}


