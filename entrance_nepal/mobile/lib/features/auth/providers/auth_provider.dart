import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';

// Auth State definitions
abstract class AuthState {
  const AuthState();
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class Authenticated extends AuthState {
  final UserModel user;
  const Authenticated(this.user);
}

class Unauthenticated extends AuthState {
  const Unauthenticated();
}

class AuthError extends AuthState {
  final String message;
  const AuthError(this.message);
}

// State Notifier
class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;

  AuthNotifier(this._repository) : super(const AuthInitial()) {
    checkAuthentication();
  }

  Future<void> checkAuthentication() async {
    state = const AuthLoading();
    try {
      final user = await _repository.getCachedUser();
      if (user != null) {
        state = Authenticated(user);
      } else {
        state = const Unauthenticated();
      }
    } catch (e) {
      state = const Unauthenticated();
    }
  }

  Future<void> login(String email, String password) async {
    state = const AuthLoading();
    final result = await _repository.login(email, password);
    if (result['success'] == true) {
      state = Authenticated(result['user'] as UserModel);
    } else {
      state = AuthError(result['message'] ?? 'Login failed');
    }
  }

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    required String confirmPassword,
    required String targetExam,
  }) async {
    state = const AuthLoading();
    final result = await _repository.register(
      name: name,
      email: email,
      password: password,
      confirmPassword: confirmPassword,
      targetExam: targetExam,
    );

    if (result['success'] == true) {
      state = const Unauthenticated();
      return result;
    } else {
      state = AuthError(result['message'] ?? 'Registration failed');
      return result;
    }
  }

  Future<Map<String, dynamic>> verifyOtp({
    required String email,
    required String code,
    required String purpose,
  }) async {
    state = const AuthLoading();
    final result = await _repository.verifyOtp(
      email: email,
      code: code,
      purpose: purpose,
    );

    if (result['success'] == true) {
      if (purpose == 'REGISTER') {
        state = Authenticated(result['user'] as UserModel);
      } else {
        state = const Unauthenticated(); // Moves to reset password
      }
      return result;
    } else {
      state = AuthError(result['message'] ?? 'Verification failed');
      return result;
    }
  }

  Future<Map<String, dynamic>> forgotPassword(String email) async {
    state = const AuthLoading();
    final result = await _repository.forgotPassword(email);
    state = const Unauthenticated();
    return result;
  }

  Future<Map<String, dynamic>> resetPassword({
    required String resetToken,
    required String newPassword,
    required String confirmPassword,
  }) async {
    state = const AuthLoading();
    final result = await _repository.resetPassword(
      resetToken: resetToken,
      newPassword: newPassword,
      confirmPassword: confirmPassword,
    );
    state = const Unauthenticated();
    return result;
  }

  Future<Map<String, dynamic>> resendOtp({
    required String email,
    required String purpose,
  }) async {
    return await _repository.resendOtp(email: email, purpose: purpose);
  }

  Future<void> logout() async {
    state = const AuthLoading();
    await _repository.logout();
    state = const Unauthenticated();
  }
}

// Global Providers
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return AuthNotifier(repository);
});
