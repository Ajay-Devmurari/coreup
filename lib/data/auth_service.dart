import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'profile_store.dart';
import 'settings_store.dart';
import 'supabase_config.dart';

class AuthActionResult {
  final bool ok;
  final bool needsOtp;
  final bool pendingOAuth;
  final bool unconfirmedEmail;
  final bool cancelled;
  final String? error;

  const AuthActionResult({
    this.ok = false,
    this.needsOtp = false,
    this.pendingOAuth = false,
    this.unconfirmedEmail = false,
    this.cancelled = false,
    this.error,
  });

  const AuthActionResult.success() : this(ok: true);
  const AuthActionResult.otp() : this(needsOtp: true);
  const AuthActionResult.oauthPending() : this(pendingOAuth: true);
  const AuthActionResult.cancelled() : this(cancelled: true);
  const AuthActionResult.unconfirmed()
      : this(
          unconfirmedEmail: true,
          error: 'This email is not verified yet.',
        );
  const AuthActionResult.failure(String msg) : this(error: msg);
}

class AuthService {
  AuthService._();

  static final ValueNotifier<User?> currentUser = ValueNotifier<User?>(null);
  static bool _initialized = false;
  static bool _googleInitialized = false;
  static StreamSubscription<AuthState>? _sub;
  static String? _lastError;
  static String? _lastUid;

  static bool get isReady => _initialized;
  static bool get isSignedIn => currentUser.value != null;
  static String? get lastError => _lastError;

  static SupabaseClient get _client => Supabase.instance.client;

  static Future<void> init() async {
    if (_initialized) return;
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.publishableKey,
      );
      _initialized = true;
      _lastError = null;
      _applyUser(_client.auth.currentUser);
      await _sub?.cancel();
      _sub = _client.auth.onAuthStateChange.listen((data) {
        _applyUser(data.session?.user ?? _client.auth.currentUser);
      });
    } catch (e) {
      _lastError = e.toString();
      debugPrint('AuthService init skipped: $e');
    }
  }

  static void _applyUser(User? user) {
    currentUser.value = user;
    if (user == null) return;
    SettingsStore.guestMode.value = false;

    final switchedAccount = _lastUid != null && _lastUid != user.id;
    _lastUid = user.id;

    final currentProf = ProfileStore.profile.value;
    if (currentProf.name == 'Athlete' || switchedAccount) {
      final metaName = user.userMetadata?['full_name']?.toString().trim() ??
          user.userMetadata?['name']?.toString().trim() ??
          '';
      final fallback = user.email?.split('@').first ?? '';
      final nextName = metaName.isNotEmpty ? metaName : fallback;
      if (nextName.isNotEmpty) {
        ProfileStore.profile.value = currentProf.copyWith(name: nextName);
      }
    }
  }

  static Future<AuthActionResult> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    if (!_initialized) await init();
    if (!_initialized) {
      return const AuthActionResult.failure(
        'Connection unavailable — check internet or rebuild app.',
      );
    }
    try {
      final res = await _client.auth.signUp(
        email: email.trim().toLowerCase(),
        password: password,
        data: {'full_name': name.trim()},
      );
      if (res.session != null) {
        _applyUser(res.user);
        return const AuthActionResult.success();
      }
      // Supabase returns empty identities without sending email when the email
      // is already registered (for example via Google Sign-In).
      if (res.user != null && (res.user!.identities?.isEmpty ?? false)) {
        return const AuthActionResult.failure(
          'This email already has an account — Sign in or tap Forgot password.',
        );
      }
      return const AuthActionResult.otp();
    } catch (e) {
      return AuthActionResult.failure(friendlyError(e));
    }
  }

  static Future<AuthActionResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (!_initialized) await init();
    if (!_initialized) {
      return const AuthActionResult.failure(
        'Connection unavailable — check internet or rebuild app.',
      );
    }
    try {
      final res = await _client.auth.signInWithPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      _applyUser(res.user);
      return const AuthActionResult.success();
    } on AuthException catch (e) {
      if (e.message.toLowerCase().contains('email not confirmed')) {
        return const AuthActionResult.unconfirmed();
      }
      return AuthActionResult.failure(friendlyError(e));
    } catch (e) {
      return AuthActionResult.failure(friendlyError(e));
    }
  }

  static Future<AuthActionResult> verifyEmailOtp({
    required String email,
    required String code,
    required OtpType type,
  }) async {
    if (!_initialized) await init();
    if (!_initialized) {
      return const AuthActionResult.failure('Connection unavailable.');
    }
    try {
      final res = await _client.auth.verifyOTP(
        email: email.trim().toLowerCase(),
        token: code.trim(),
        type: type,
      );
      if (res.session == null && res.user == null) {
        return const AuthActionResult.failure('Invalid or expired OTP code.');
      }
      _applyUser(res.user ?? _client.auth.currentUser);
      return const AuthActionResult.success();
    } catch (e) {
      return AuthActionResult.failure(friendlyError(e, isOtp: true));
    }
  }

  static Future<AuthActionResult> resendEmailOtp({
    required String email,
    required OtpType type,
  }) async {
    if (!_initialized) await init();
    if (!_initialized) {
      return const AuthActionResult.failure('Connection unavailable.');
    }
    try {
      if (type == OtpType.recovery) {
        await _client.auth.resetPasswordForEmail(email.trim().toLowerCase());
      } else {
        await _client.auth.resend(
          type: type,
          email: email.trim().toLowerCase(),
        );
      }
      return const AuthActionResult.success();
    } catch (e) {
      return AuthActionResult.failure(friendlyError(e));
    }
  }

  static Future<AuthActionResult> sendPasswordResetOtp(String email) async {
    if (!_initialized) await init();
    if (!_initialized) {
      return const AuthActionResult.failure(
        'Connection unavailable — check internet or rebuild app.',
      );
    }
    final clean = email.trim().toLowerCase();
    try {
      final exists = await _client.rpc(
        'check_registered_email',
        params: {'target_email': clean},
      );
      if (exists != true) {
        return const AuthActionResult.failure(
          'No account found with this email — create an account first.',
        );
      }
    } on PostgrestException catch (e) {
      debugPrint('check_registered_email RPC error (${e.code}): ${e.message}');
      if (e.code == 'PGRST202' ||
          e.code == '42883' ||
          e.message.contains('check_registered_email')) {
        return const AuthActionResult.failure(
          'Setup needed: run check_registered_email SQL in Supabase.',
        );
      }
      return AuthActionResult.failure(friendlyError(e));
    } catch (e) {
      return AuthActionResult.failure(friendlyError(e));
    }
    return resendEmailOtp(email: clean, type: OtpType.recovery);
  }

  static Future<AuthActionResult> updatePassword(String newPassword) async {
    if (!_initialized) {
      return const AuthActionResult.failure('Session unavailable.');
    }
    try {
      final res = await _client.auth.updateUser(
        UserAttributes(password: newPassword),
      );
      _applyUser(res.user ?? _client.auth.currentUser);
      return const AuthActionResult.success();
    } catch (e) {
      return AuthActionResult.failure(friendlyError(e));
    }
  }

  static Future<AuthActionResult> signInWithGoogle() async {
    if (!_initialized) await init();
    if (!_initialized) {
      return const AuthActionResult.failure(
        'Connection unavailable — check internet or rebuild app.',
      );
    }

    if (SupabaseConfig.googleWebClientId.trim().isNotEmpty) {
      try {
        if (!_googleInitialized) {
          await GoogleSignIn.instance.initialize(
            serverClientId: SupabaseConfig.googleWebClientId.trim(),
          );
          _googleInitialized = true;
        }
        final account = await GoogleSignIn.instance.authenticate();
        final idToken = account.authentication.idToken;
        if (idToken == null || idToken.isEmpty) {
          return const AuthActionResult.failure(
            'Could not read Google ID token.',
          );
        }
        final res = await _client.auth.signInWithIdToken(
          provider: OAuthProvider.google,
          idToken: idToken,
        );
        _applyUser(res.user);
        return const AuthActionResult.success();
      } on GoogleSignInException catch (e) {
        debugPrint(
          'GoogleSignInException: code=${e.code}, desc=${e.description}, details=${e.details}',
        );
        if (e.code == GoogleSignInExceptionCode.canceled) {
          final desc = e.description?.trim() ?? '';
          final low = desc.toLowerCase();
          final dismissedByUser = desc.isEmpty ||
              low.contains('cancelled by user') ||
              low.contains('canceled by user') ||
              low.contains('cancelled by the user') ||
              low.contains('canceled by the user') ||
              low.startsWith('[16]');
          if (dismissedByUser) {
            return const AuthActionResult.cancelled();
          }
          return AuthActionResult.failure(friendlyError(e));
        }
        return AuthActionResult.failure(friendlyError(e));
      } catch (e) {
        return AuthActionResult.failure(friendlyError(e));
      }
    }

    try {
      final launched = await _client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: SupabaseConfig.oauthRedirectUrl,
        authScreenLaunchMode: LaunchMode.externalApplication,
      );
      if (!launched) {
        return const AuthActionResult.failure(
          'Could not open Google sign-in.',
        );
      }
      return const AuthActionResult.oauthPending();
    } catch (e) {
      return AuthActionResult.failure(friendlyError(e));
    }
  }

  static void continueAsGuest() {
    SettingsStore.guestMode.value = true;
  }

  static Future<void> signOut() async {
    SettingsStore.guestMode.value = false;
    currentUser.value = null;
    try {
      if (_googleInitialized) {
        await GoogleSignIn.instance.signOut();
      }
    } catch (_) {}
    try {
      if (_initialized) {
        await _client.auth.signOut();
      }
    } catch (_) {}
  }

  static String friendlyError(Object err, {bool isOtp = false}) {
    debugPrint('AuthService error (${err.runtimeType}): $err');
    if (err is AuthException) {
      var msg = err.message.trim();
      if (msg.startsWith('{')) {
        try {
          final parsed = jsonDecode(msg);
          if (parsed is Map) {
            final m = (parsed['message'] ?? parsed['msg'])?.toString().trim();
            if (m != null && m.isNotEmpty) msg = m;
          }
        } catch (_) {}
      }
      final low = msg.toLowerCase();
      if (low.contains('invalid login credentials')) {
        return 'Wrong email or password.';
      }
      if (low.contains('email not confirmed')) {
        return 'This email is not verified yet.';
      }
      if (low.contains('user already registered')) {
        return 'Account already exists — try signing in.';
      }
      if (low.contains('email_address_invalid') ||
          low.contains('unable to validate email') ||
          (low.contains('email') && low.contains('invalid'))) {
        return 'Please enter a valid email address.';
      }
      if (low.contains('weak_password') ||
          low.contains('password should be')) {
        return 'Password is too weak — use at least 6 characters with letters and numbers.';
      }
      if (low.contains('same_password') ||
          low.contains('different from the old password')) {
        return 'New password must be different from your old password.';
      }
      if (low.contains('token has expired') ||
          low.contains('otp_expired') ||
          (isOtp && low.contains('invalid'))) {
        return 'Code is invalid or expired. Try resending.';
      }
      if (low.contains('rate limit') || low.contains('seconds')) {
        return 'Too many attempts — wait a few minutes and retry.';
      }
      if (low.contains('upstream request timeout') ||
          err.statusCode == '504') {
        return 'Server timed out — check your connection and try again.';
      }
      if (low.contains('error sending confirmation email') ||
          low.contains('error sending recovery email')) {
        return 'Could not send email right now — check Supabase SMTP settings.';
      }
      if (low.contains('provider is not enabled') ||
          low.contains('unsupported provider')) {
        return 'Enable Google provider with Client ID in Supabase first.';
      }
      if (msg.isNotEmpty) return msg;
    }
    if (err is GoogleSignInException) {
      final desc = err.description?.trim() ?? '';
      return desc.isNotEmpty
          ? 'Google (${err.code.name}): $desc'
          : 'Google sign-in failed (${err.code.name}).';
    }
    if (err is MissingPluginException) {
      return 'Rebuild & reinstall app to use this feature.';
    }
    if (err is PlatformException) {
      if (err.code == 'ACTIVITY_NOT_FOUND') {
        return 'Could not open browser for Google sign-in.';
      }
      final msg = err.message?.trim() ?? '';
      if (msg.isNotEmpty) return msg;
    }
    final raw = err.toString().toLowerCase();
    if (raw.contains('socketexception') ||
        raw.contains('failed host lookup') ||
        raw.contains('network')) {
      return 'No internet connection.';
    }
    final line = err.toString().trim().split('\n').first;
    if (line.isNotEmpty && line.length <= 90) return line;
    return line.isNotEmpty
        ? '${line.substring(0, 87)}...'
        : 'Something went wrong. Please try again.';
  }
}
