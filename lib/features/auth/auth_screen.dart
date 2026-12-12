import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/app_constants.dart';
import '../../app/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/press_scale.dart';
import '../../data/auth_service.dart';
import '../../data/auth_validator.dart';
import '../../data/settings_store.dart';
import 'auth_widgets.dart';
import 'otp_verify_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passFocus = FocusNode();

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  )..forward();

  bool _isSignUp = false;
  bool _forgotMode = false;
  bool _googleLoading = false;
  ButtonPhase _phase = ButtonPhase.idle;
  int _shakeCount = 0;

  @override
  void initState() {
    super.initState();
    AuthService.currentUser.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    dismissAuthToast();
    AuthService.currentUser.removeListener(_onAuthChanged);
    _intro.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passFocus.dispose();
    super.dispose();
  }

  void _onAuthChanged() {
    if (!mounted) return;
    if (AuthService.isSignedIn && !_forgotMode && _phase != ButtonPhase.success) {
      _enterApp();
    }
  }

  void _enterApp() {
    dismissAuthToast();
    final target = SettingsStore.onboardingDone.value
        ? AppRoutes.home
        : AppRoutes.onboarding;
    Navigator.of(context).pushNamedAndRemoveUntil(target, (_) => false);
  }

  void _fail(String msg, {bool unconfirmed = false, FocusNode? focus}) {
    SettingsStore.hapticMedium();
    setState(() {
      _phase = ButtonPhase.idle;
      _googleLoading = false;
      _shakeCount += 1;
    });
    focus?.requestFocus();
    showAuthToast(
      context,
      message: msg,
      actionLabel: unconfirmed ? 'Send OTP →' : null,
      onAction: unconfirmed ? _sendVerificationFromSignIn : null,
    );
  }

  Future<void> _submit() async {
    if (_phase != ButtonPhase.idle || _googleLoading) return;
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim().toLowerCase();
    final pass = _passCtrl.text;

    final nameErr =
        _isSignUp && !_forgotMode ? AuthValidator.validateName(name) : null;
    if (nameErr != null) {
      _fail(nameErr, focus: _nameFocus);
      return;
    }

    final emailErr = AuthValidator.validateEmail(email);
    if (emailErr != null) {
      _fail(emailErr, focus: _emailFocus);
      return;
    }

    final passErr = !_forgotMode
        ? AuthValidator.validatePassword(pass, isSignUp: _isSignUp)
        : null;
    if (passErr != null) {
      _fail(passErr, focus: _passFocus);
      return;
    }

    FocusScope.of(context).unfocus();
    dismissAuthToast();
    SettingsStore.hapticSelection();
    setState(() => _phase = ButtonPhase.loading);

    if (_isSignUp || _forgotMode) {
      final domainErr = await AuthValidator.verifyEmailDomain(email);
      if (!mounted) return;
      if (domainErr != null) {
        _fail(domainErr, focus: _emailFocus);
        return;
      }
    }

    if (_forgotMode) {
      final res = await AuthService.sendPasswordResetOtp(email);
      if (!mounted) return;
      if (!res.ok) {
        _fail(res.error ?? 'Could not send recovery code.');
        return;
      }
      setState(() => _phase = ButtonPhase.idle);
      _openOtp(email, OtpType.recovery);
      return;
    }

    final res = _isSignUp
        ? await AuthService.signUpWithEmail(
            name: name,
            email: email,
            password: pass,
          )
        : await AuthService.signInWithEmail(email: email, password: pass);

    if (!mounted) return;

    if (res.needsOtp) {
      setState(() => _phase = ButtonPhase.idle);
      _openOtp(email, OtpType.signup);
      return;
    }
    if (res.unconfirmedEmail) {
      _fail(
        res.error ?? 'This email is not verified yet.',
        unconfirmed: true,
      );
      return;
    }
    if (!res.ok) {
      _fail(res.error ?? 'Authentication failed.');
      return;
    }

    SettingsStore.hapticHeavy();
    setState(() => _phase = ButtonPhase.success);
    await Future<void>.delayed(const Duration(milliseconds: 520));
    if (mounted) _enterApp();
  }

  Future<void> _sendVerificationFromSignIn() async {
    if (_phase != ButtonPhase.idle || _googleLoading) return;
    final email = _emailCtrl.text.trim().toLowerCase();
    final emailErr = AuthValidator.validateEmail(email);
    if (emailErr != null) {
      _fail(emailErr, focus: _emailFocus);
      return;
    }
    SettingsStore.hapticSelection();
    setState(() => _phase = ButtonPhase.loading);
    final domainErr = await AuthValidator.verifyEmailDomain(email);
    if (!mounted) return;
    if (domainErr != null) {
      _fail(domainErr, focus: _emailFocus);
      return;
    }
    final res = await AuthService.resendEmailOtp(
      email: email,
      type: OtpType.signup,
    );
    if (!mounted) return;
    setState(() => _phase = ButtonPhase.idle);
    if (!res.ok) {
      _fail(res.error ?? 'Could not send verification OTP.');
      return;
    }
    _openOtp(email, OtpType.signup);
  }

  void _openOtp(String email, OtpType type) {
    dismissAuthToast();
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 380),
        pageBuilder: (_, _, _) => OtpVerifyScreen(email: email, type: type),
        transitionsBuilder: (_, anim, _, child) {
          final c = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: c,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.08, 0),
                end: Offset.zero,
              ).animate(c),
              child: child,
            ),
          );
        },
      ),
    );
  }

  Future<void> _googleSignIn() async {
    if (_googleLoading || _phase != ButtonPhase.idle) return;
    dismissAuthToast();
    SettingsStore.hapticSelection();
    setState(() => _googleLoading = true);

    final res = await AuthService.signInWithGoogle();
    if (!mounted) return;
    setState(() => _googleLoading = false);

    if (res.ok) {
      SettingsStore.hapticHeavy();
      _enterApp();
      return;
    }
    if (res.pendingOAuth || res.cancelled) return;
    _fail(res.error ?? 'Google sign-in failed.');
  }

  void _skipOffline() {
    SettingsStore.hapticSelection();
    final wasGuest = SettingsStore.guestMode.value;
    AuthService.continueAsGuest();
    if (wasGuest && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    _enterApp();
  }

  Widget _stagger(double start, double end, Widget child) {
    final curve = CurvedAnimation(
      parent: _intro,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(curve),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return Scaffold(
      body: AnimatedAuthBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _stagger(0.0, 0.35, _brandHeader(p)),
                    const SizedBox(height: 22),
                    _stagger(0.15, 0.50, _modeBar(p)),
                    const SizedBox(height: 16),
                    _stagger(0.28, 0.72, _formCard(p)),
                    const SizedBox(height: 18),
                    _stagger(0.45, 0.85, _googleCard(p)),
                    const SizedBox(height: 14),
                    _stagger(0.60, 1.0, _guestRow(p)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _brandHeader(AppPalette p) {
    final headline = _forgotMode
        ? 'Reset password'
        : (_isSignUp ? 'Create account' : 'Welcome back');
    final sub = _forgotMode
        ? 'Enter your email and we will send a 6-digit recovery OTP.'
        : (_isSignUp
            ? 'Start free at home — sync your routines & progress.'
            : 'Sign in to continue your home workout streak.');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: p.surfaceHigh,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: p.track),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.fitness_center_rounded, size: 14, color: p.accent),
              const SizedBox(width: 6),
              Text(
                AppConstants.appName,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          switchInCurve: Curves.easeOutCubic,
          child: Align(
            key: ValueKey<String>(headline),
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  headline,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  sub,
                  style: TextStyle(
                    color: p.textMuted,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _modeBar(AppPalette p) {
    if (_forgotMode) {
      return PressScale(
        scale: 0.95,
        onTap: () {
          SettingsStore.hapticSelection();
          dismissAuthToast();
          setState(() => _forgotMode = false);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: p.surfaceHigh,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.arrow_back_rounded, size: 15, color: p.accent),
              const SizedBox(width: 6),
              Text(
                'Back to Sign in',
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.surfaceHigh,
        borderRadius: BorderRadius.circular(15),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth / 2;
          return Stack(
            children: [
              AnimatedAlign(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                alignment: _isSignUp
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: Container(
                  width: w,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: p.accent,
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (!_isSignUp) return;
                        SettingsStore.hapticSelection();
                        dismissAuthToast();
                        setState(() => _isSignUp = false);
                      },
                      child: Center(
                        child: Text(
                          'Sign in',
                          style: TextStyle(
                            color: !_isSignUp ? p.onAccent : p.textMuted,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (_isSignUp) return;
                        SettingsStore.hapticSelection();
                        dismissAuthToast();
                        setState(() => _isSignUp = true);
                      },
                      child: Center(
                        child: Text(
                          'Create account',
                          style: TextStyle(
                            color: _isSignUp ? p.onAccent : p.textMuted,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _formCard(AppPalette p) {
    final cta = _forgotMode
        ? 'Send OTP code'
        : (_isSignUp ? 'Create account & send OTP' : 'Sign in');

    return ShakeBox(
      trigger: _shakeCount,
      child: GlassCard(
        radius: 24,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              child: _isSignUp && !_forgotMode
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AnimatedAuthField(
                        controller: _nameCtrl,
                        focusNode: _nameFocus,
                        hint: 'Your name (e.g. Raj)',
                        icon: Icons.person_outline_rounded,
                        autofillHints: const [AutofillHints.name],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            AnimatedAuthField(
              controller: _emailCtrl,
              focusNode: _emailFocus,
              hint: 'Email address',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction:
                  _forgotMode ? TextInputAction.done : TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              onSubmitted: _forgotMode ? (_) => _submit() : null,
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              child: !_forgotMode
                  ? Column(
                      children: [
                        const SizedBox(height: 12),
                        AnimatedAuthField(
                          controller: _passCtrl,
                          focusNode: _passFocus,
                          hint: _isSignUp
                              ? 'Password (6+ chars, A-z & 0-9)'
                              : 'Password',
                          icon: Icons.lock_outline_rounded,
                          isPassword: true,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          onChanged: _isSignUp ? (_) => setState(() {}) : null,
                          onSubmitted: (_) => _submit(),
                        ),
                        if (_isSignUp)
                          PasswordStrengthBar(password: _passCtrl.text),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
            if (!_isSignUp && !_forgotMode)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    SettingsStore.hapticSelection();
                    dismissAuthToast();
                    setState(() => _forgotMode = true);
                  },
                  child: Text(
                    'Forgot password?',
                    style: TextStyle(
                      color: p.accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              )
            else
              const SizedBox(height: 14),
            MorphActionButton(
              label: cta,
              phase: _phase,
              onTap: _submit,
            ),
          ],
        ),
      ),
    );
  }

  Widget _googleCard(AppPalette p) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Divider(color: p.track)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'or',
                style: TextStyle(color: p.textMuted, fontSize: 12),
              ),
            ),
            Expanded(child: Divider(color: p.track)),
          ],
        ),
        const SizedBox(height: 14),
        PressScale(
          scale: 0.97,
          onTap: _googleLoading ? null : _googleSignIn,
          child: GlassCard(
            radius: 18,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_googleLoading)
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: p.accent,
                    ),
                  )
                else
                  const GoogleMark(size: 18),
                const SizedBox(width: 10),
                Text(
                  'Continue with Google',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _guestRow(AppPalette p) {
    return Center(
      child: PressScale(
        scale: 0.95,
        onTap: _skipOffline,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            'Continue offline without account',
            style: TextStyle(
              color: p.textMuted,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
