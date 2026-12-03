import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'firebase_bootstrap.dart';

/// Platform-agnostic user identity used across presentation & domain layers.
@immutable
class AppUser {
  const AppUser({
    required this.uid,
    required this.displayName,
    this.email,
    this.photoUrl,
    this.isDemo = false,
  });

  final String uid;
  final String displayName;
  final String? email;
  final String? photoUrl;
  final bool isDemo;

  static const AppUser demoAdventurer = AppUser(
    uid: 'demo-adventurer',
    displayName: 'Tavern Adventurer',
    email: 'demo@cozyrpg.local',
    isDemo: true,
  );

  factory AppUser.fromFirebaseUser(User user) {
    final fallbackName = user.email?.split('@').first ?? 'Adventurer';
    return AppUser(
      uid: user.uid,
      displayName: (user.displayName != null && user.displayName!.trim().isNotEmpty)
          ? user.displayName!.trim()
          : fallbackName,
      email: user.email,
      photoUrl: user.photoURL,
      isDemo: false,
    );
  }
}

@immutable
class AuthState {
  const AuthState({
    this.user,
    this.isBusy = false,
    this.errorMessage,
  });

  final AppUser? user;
  final bool isBusy;
  final String? errorMessage;

  bool get isSignedIn => user != null;

  AuthState copyWith({
    AppUser? user,
    bool clearUser = false,
    bool? isBusy,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isBusy: isBusy ?? this.isBusy,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Manages Firebase Auth (Email/Password + Google Sign-In) and Local Demo Mode.
class AuthController extends Notifier<AuthState> {
  StreamSubscription<User?>? _authSub;
  bool _googleSignInInitialized = false;

  @override
  AuthState build() {
    final bootstrap = ref.watch(firebaseBootstrapProvider);

    ref.onDispose(() {
      _authSub?.cancel();
      _authSub = null;
    });

    if (bootstrap.isConfigured) {
      final auth = FirebaseAuth.instance;
      _authSub?.cancel();
      _authSub = auth.authStateChanges().listen((firebaseUser) {
        if (firebaseUser != null) {
          state = AuthState(user: AppUser.fromFirebaseUser(firebaseUser));
        } else if (state.user?.isDemo != true) {
          state = const AuthState();
        }
      });

      final current = auth.currentUser;
      if (current != null) {
        return AuthState(user: AppUser.fromFirebaseUser(current));
      }
      return const AuthState();
    }

    // When Firebase isn't configured yet, start on the Tavern Gate (AuthScreen)
    // where 1-tap Demo Mode enters the app immediately.
    return const AuthState();
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  /// Signs into an instant offline Demo Adventurer profile for local preview.
  void enterDemoMode({String? customName}) {
    final trimmed = customName?.trim();
    state = AuthState(
      user: AppUser(
        uid: AppUser.demoAdventurer.uid,
        displayName: (trimmed != null && trimmed.isNotEmpty)
            ? trimmed
            : AppUser.demoAdventurer.displayName,
        email: AppUser.demoAdventurer.email,
        isDemo: true,
      ),
    );
  }

  /// Email & Password sign-in (Android, Windows Desktop, and Web).
  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final bootstrap = ref.read(firebaseBootstrapProvider);
    if (!bootstrap.isConfigured) {
      state = state.copyWith(
        errorMessage:
            'Firebase is not linked yet. Use "Enter Local Demo" below, or run flutterfire configure to enable cloud sign-in.',
      );
      return false;
    }

    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user != null) {
        state = AuthState(user: AppUser.fromFirebaseUser(user));
        return true;
      }
      state = state.copyWith(
        isBusy: false,
        errorMessage: 'Sign-in succeeded without a user profile.',
      );
      return false;
    } on FirebaseAuthException catch (e) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: _friendlyAuthError(e),
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: 'Could not sign in: $e',
      );
      return false;
    }
  }

  /// Registers a new adventurer with Email & Password.
  Future<bool> registerWithEmail({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final bootstrap = ref.read(firebaseBootstrapProvider);
    if (!bootstrap.isConfigured) {
      state = state.copyWith(
        errorMessage:
            'Firebase is not linked yet. Use "Enter Local Demo" below to start immediately.',
      );
      return false;
    }

    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: email.trim(),
            password: password,
          );
      final user = credential.user;
      if (user != null) {
        if (displayName.trim().isNotEmpty) {
          await user.updateDisplayName(displayName.trim());
          await user.reload();
        }
        final refreshed = FirebaseAuth.instance.currentUser ?? user;
        state = AuthState(user: AppUser.fromFirebaseUser(refreshed));
        return true;
      }
      state = state.copyWith(
        isBusy: false,
        errorMessage: 'Account creation did not return a user.',
      );
      return false;
    } on FirebaseAuthException catch (e) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: _friendlyAuthError(e),
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: 'Registration failed: $e',
      );
      return false;
    }
  }

  /// Platform-aware Google Sign-In:
  /// - Web: `FirebaseAuth.signInWithPopup(GoogleAuthProvider())`
  /// - Android / iOS: `GoogleSignIn.instance` v7 + `GoogleAuthProvider.credential`
  /// - Windows Desktop: Displays clean guidance to use Email/Password.
  Future<bool> signInWithGoogle() async {
    final bootstrap = ref.read(firebaseBootstrapProvider);
    if (!bootstrap.isConfigured) {
      state = state.copyWith(
        errorMessage:
            'Google Sign-In activates once Firebase is linked via flutterfire configure. Try "Enter Local Demo" for instant access.',
      );
      return false;
    }

    state = state.copyWith(isBusy: true, clearError: true);
    try {
      if (kIsWeb) {
        final provider = GoogleAuthProvider()..addScope('email');
        final credential = await FirebaseAuth.instance.signInWithPopup(provider);
        final user = credential.user;
        if (user != null) {
          state = AuthState(user: AppUser.fromFirebaseUser(user));
          return true;
        }
        state = state.copyWith(isBusy: false);
        return false;
      }

      if (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux) {
        state = state.copyWith(
          isBusy: false,
          errorMessage:
              'Native Google Sign-In is available on Android and Web. On Desktop, sign in with Email & Password using the same account.',
        );
        return false;
      }

      if (!_googleSignInInitialized) {
        await GoogleSignIn.instance.initialize();
        _googleSignInInitialized = true;
      }
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        state = state.copyWith(
          isBusy: false,
          errorMessage: 'Google Sign-In did not return an ID token.',
        );
        return false;
      }
      final oauth = GoogleAuthProvider.credential(idToken: idToken);
      final userCred = await FirebaseAuth.instance.signInWithCredential(oauth);
      final user = userCred.user;
      if (user != null) {
        state = AuthState(user: AppUser.fromFirebaseUser(user));
        return true;
      }
      state = state.copyWith(isBusy: false);
      return false;
    } on GoogleSignInException catch (e) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: e.code == GoogleSignInExceptionCode.canceled
            ? 'Google Sign-In was cancelled.'
            : 'Google Sign-In error: ${e.description ?? e.code.name}',
      );
      return false;
    } on FirebaseAuthException catch (e) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: _friendlyAuthError(e),
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: 'Google Sign-In failed: $e',
      );
      return false;
    }
  }

  Future<void> signOut() async {
    final wasDemo = state.user?.isDemo ?? false;
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      if (!wasDemo && ref.read(firebaseBootstrapProvider).isConfigured) {
        await FirebaseAuth.instance.signOut();
        if (!kIsWeb &&
            (defaultTargetPlatform == TargetPlatform.android ||
                defaultTargetPlatform == TargetPlatform.iOS) &&
            _googleSignInInitialized) {
          await GoogleSignIn.instance.signOut();
        }
      }
    } finally {
      state = const AuthState();
    }
  }

  String _friendlyAuthError(FirebaseAuthException e) {
    return switch (e.code) {
      'user-not-found' || 'invalid-credential' =>
        'No matching guild account found. Check your email and password.',
      'wrong-password' => 'Incorrect password. Please try again.',
      'email-already-in-use' =>
        'An account already exists for that email. Try signing in instead.',
      'weak-password' => 'Please use a stronger password (at least 6 characters).',
      'invalid-email' => 'That email address format looks invalid.',
      'network-request-failed' =>
        'Network unavailable. Reconnect to sign in for the first time.',
      _ => e.message ?? 'Authentication error (${e.code}).',
    };
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

final currentUserProvider = Provider<AppUser?>((ref) {
  return ref.watch(authControllerProvider).user;
});
