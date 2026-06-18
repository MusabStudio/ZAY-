import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import '../env/env_config.dart';

class AuthState {
  final bool isLoading;
  final bool isLoggedIn;
  final String? userId;
  final String? email;
  final String? error;

  const AuthState({
    this.isLoading = false,
    this.isLoggedIn = false,
    this.userId,
    this.email,
    this.error,
  });

  AuthState copyWith({
    bool? isLoading,
    bool? isLoggedIn,
    String? userId,
    String? email,
    String? error,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      userId: userId ?? this.userId,
      email: email ?? this.email,
      error: error,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState());

  supabase.SupabaseClient? get _client {
    if (!EnvConfig().hasSupabase) return null;
    try {
      return supabase.Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  Future<void> init() async {
    final client = _client;
    if (client == null) return;

    final session = client.auth.currentSession;
    if (session != null) {
      state = state.copyWith(
        isLoggedIn: true,
        userId: session.user.id,
        email: session.user.email,
      );
    }

    client.auth.onAuthStateChange.listen((data) {
      final session = data.session;
      if (session != null) {
        state = state.copyWith(
          isLoggedIn: true,
          userId: session.user.id,
          email: session.user.email,
          isLoading: false,
        );
      } else {
        state = const AuthState();
      }
    });
  }

  Future<void> signInWithEmail(String email, String password) async {
    final client = _client;
    if (client == null) {
      state = state.copyWith(error: 'Cannot connect to server. Check your internet and Supabase settings.');
      return;
    }

    state = state.copyWith(isLoading: true, error: null);
    try {
      await client.auth.signInWithPassword(email: email, password: password);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Sign in failed. Check your credentials and ensure Email/Password auth is enabled in your Supabase project.');
    }
  }

  Future<void> signUp(String email, String password) async {
    final client = _client;
    if (client == null) {
      state = state.copyWith(error: 'Cannot connect to server. Check your internet and Supabase settings.');
      return;
    }

    state = state.copyWith(isLoading: true, error: null);
    try {
      await client.auth.signUp(email: email, password: password);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Sign up failed. Ensure email/password sign-ups are enabled in your Supabase Authentication settings.');
    }
  }

  void guestLogin() {
    state = state.copyWith(
      isLoggedIn: true,
      userId: 'guest',
      email: 'Offline User',
      isLoading: false,
    );
  }

  Future<void> signOut() async {
    final client = _client;
    if (client != null) {
      await client.auth.signOut();
    }
    state = const AuthState();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});
