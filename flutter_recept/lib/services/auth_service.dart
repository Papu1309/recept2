import 'package:supabase_flutter/supabase_flutter.dart';

import '../main.dart';

class AuthService {
  const AuthService();

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
    } on AuthException catch (e) {
      throw AuthFriendlyException(e.message);
    } catch (_) {
      throw const AuthFriendlyException(
        'Произошла непредвиденная ошибка при входе. Попробуйте ещё раз.',
      );
    }
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String name,
  }) async {
    try {
      await supabase.auth.signUp(
        email: email,
        password: password,
        data: {
          'name': name,
        },
      );
    } on AuthException catch (e) {
      throw AuthFriendlyException(e.message);
    } catch (_) {
      throw const AuthFriendlyException(
        'Произошла непредвиденная ошибка при регистрации. Попробуйте ещё раз.',
      );
    }
  }

  Future<void> signOut() async {
    try {
      await supabase.auth.signOut();
    } on AuthException catch (e) {
      throw AuthFriendlyException(e.message);
    } catch (_) {
      throw const AuthFriendlyException(
        'Не удалось выйти из аккаунта. Повторите попытку.',
      );
    }
  }

  User? get currentUser => supabase.auth.currentUser;
}

class AuthFriendlyException implements Exception {
  final String message;

  const AuthFriendlyException(this.message);

  @override
  String toString() => message;
}


