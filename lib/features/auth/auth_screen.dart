import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/app_constants.dart';
import '../../app/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/press_scale.dart';
import '../../data/auth_service.dart';
import '../../data/auth_validator.dart';
import '../../data/settings_store.dart';
import 'auth_widgets.dart';
import 'otp_verify_screen.dart';

enum _AuthPage { signIn, signUp, forgot }

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with TickerProviderStateMixin {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passFocus = FocusNode();

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 780),
  )..forward();

  final DepthPushController _depthCtrl = DepthPushController();

  _AuthPage _page = _AuthPage.signIn;
  bool _googleLoading = false;
  ButtonPhase _phase = ButtonPhase.idle;
  int _shakeCount = 0;

  bool get _isSignUp => _page == _AuthPage.signUp;
  bool get _forgotMode => _page == _AuthPage.forgot;

  @override
  void initState() {
    super.initState();
    AuthService.currentUser.addListener(_onAuthChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) FocusScope.of(context).unfocus();
    });
  }

  @override
  void dispose() {
    dismissAuthToast();
    AuthService.currentUser.removeListener(_onAuthChanged);
    _intro.dispose();
    _depthCtrl.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passFocus.dispose();
    super.dispose();
  }

  void _openPage(_AuthPage target) {
    if (target == _page) return;
    FocusScope.of(context).unfocus();
    SettingsStore.hapticSelection();
    dismissAuthToast();

    final forward = target != _AuthPage.signIn;
    _depthCtrl.trigger(
      forward: forward,
      applyChange: () {
        if (!mounted) return;
        setState(() => _page = target);
        _intro.duration = const Duration(milliseconds: 580);
        _intro.forward(from: 0);
      },
    );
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

  void _fail(String msg, {bool unconfirmed = false}) {
    SettingsStore.hapticMedium();
    setState(() {
      _phase = ButtonPhase.idle;
      _googleLoading = false;
      _shakeCount += 1;
    });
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

    final nameErr = _isSignUp ? AuthValidator.validateName(name) : null;
    if (nameErr != null) {
      _fail(nameErr);
      return;
    }

    final emailErr = AuthValidator.validateEmail(email);
    if (emailErr != null) {
      _fail(emailErr);
      return;
    }

    final passErr = !_forgotMode
        ? AuthValidator.validatePassword(pass, isSignUp: _isSignUp)
        : null;
    if (passErr != null) {
      _fail(passErr);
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
        _fail(domainErr);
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
      _fail(emailErr);
      return;
    }
    SettingsStore.hapticSelection();
    setState(() => _phase = ButtonPhase.loading);
    final domainErr = await AuthValidator.verifyEmailDomain(email);
    if (!mounted) return;
    if (domainErr != null) {
      _fail(domainErr);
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
    FocusScope.of(context).unfocus();
    Navigator.of(context)
        .push(
      MinimalDepthRoute<void>(
        builder: (_) => OtpVerifyScreen(email: email, type: type),
      ),
    )
        .then((_) {
      if (mounted) FocusManager.instance.primaryFocus?.unfocus();
    });
  }

  Future<void> _googleSignIn() async {
    if (_googleLoading || _phase != ButtonPhase.idle) return;
    FocusScope.of(context).unfocus();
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

  Widget _stagger(double start, double end, Widget child) {
    final curve = CurvedAnimation(
      parent: _intro,
      curve: Interval(start, end, curve: const Cubic(0.22, 1.0, 0.36, 1.0)),
    );
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.10),
          end: Offset.zero,
        ).animate(curve),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return PopScope(
      canPop: _page == _AuthPage.signIn,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _page != _AuthPage.signIn) {
          _openPage(_AuthPage.signIn);
        }
      },
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: DepthPushLayer(
          controller: _depthCtrl,
          child: Scaffold(
            body: AnimatedAuthBackdrop(
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 12, 22, 0),
                      child: _topBar(p),
                    ),
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 420),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _stagger(0.0, 0.42, _headline(p)),
                                const SizedBox(height: 28),
                                _stagger(0.14, 0.68, _formBody(p)),
                                if (!_forgotMode) ...[
                                  const SizedBox(height: 22),
                                  _stagger(0.32, 0.85, _googleSection(p)),
                                ],
                                const SizedBox(height: 24),
                                _stagger(0.46, 1.0, _bottomSwitch(p)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar(AppPalette p) {
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          if (_page != _AuthPage.signIn)
            PressScale(
              scale: 0.92,
              onTap: () => _openPage(_AuthPage.signIn),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: p.surfaceHigh,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: p.track),
                ),
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: p.textPrimary,
                  size: 19,
                ),
              ),
            )
          else
            Row(
              children: [
                Icon(Icons.fitness_center_rounded, size: 17, color: p.accent),
                const SizedBox(width: 7),
                Text(
                  AppConstants.appName,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _headline(AppPalette p) {
    final title = switch (_page) {
      _AuthPage.signIn => 'Welcome back.',
      _AuthPage.signUp => 'Create account.',
      _AuthPage.forgot => 'Reset password.',
    };
    final sub = switch (_page) {
      _AuthPage.signIn => 'Sign in to continue your home workout streak.',
      _AuthPage.signUp => 'Start free at home — keep your workouts synced.',
      _AuthPage.forgot => 'Enter your email and we will send a 6-digit OTP.',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRect(
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.9),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: _intro,
              curve: const Interval(
                0.0,
                0.55,
                curve: Cubic(0.22, 1.0, 0.36, 1.0),
              ),
            )),
            child: Text(
              title,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 34,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.8,
                height: 1.08,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          sub,
          style: TextStyle(
            color: p.textMuted,
            fontSize: 14,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _formBody(AppPalette p) {
    final cta = switch (_page) {
      _AuthPage.signIn => 'Sign in',
      _AuthPage.signUp => 'Create account',
      _AuthPage.forgot => 'Send 6-digit code',
    };

    return ShakeBox(
      trigger: _shakeCount,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_isSignUp) ...[
            AnimatedAuthField(
              controller: _nameCtrl,
              focusNode: _nameFocus,
              hint: 'Full name',
              icon: Icons.person_outline_rounded,
              autofillHints: const [AutofillHints.name],
            ),
            const SizedBox(height: 12),
          ],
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
          if (!_forgotMode) ...[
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
            if (_isSignUp) PasswordStrengthBar(password: _passCtrl.text),
          ],
          if (_page == _AuthPage.signIn) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: PressScale(
                scale: 0.95,
                onTap: () => _openPage(_AuthPage.forgot),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 6,
                  ),
                  child: Text(
                    'Forgot password?',
                    style: TextStyle(
                      color: p.textMuted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ] else
            const SizedBox(height: 20),
          MorphActionButton(
            label: cta,
            phase: _phase,
            onTap: _submit,
          ),
        ],
      ),
    );
  }

  Widget _googleSection(AppPalette p) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Divider(color: p.track)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                'or',
                style: TextStyle(
                  color: p.textDim,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(child: Divider(color: p.track)),
          ],
        ),
        const SizedBox(height: 16),
        PressScale(
          scale: 0.97,
          onTap: _googleLoading ? null : _googleSignIn,
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              color: p.surfaceHigh.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.track),
            ),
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
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _bottomSwitch(AppPalette p) {
    if (_forgotMode) return const SizedBox.shrink();

    final prompt = _isSignUp ? 'Already have an account?' : 'New to CoreUp?';
    final action = _isSignUp ? 'Sign in' : 'Create account';
    final target = _isSignUp ? _AuthPage.signIn : _AuthPage.signUp;

    return Center(
      child: PressScale(
        scale: 0.96,
        onTap: () => _openPage(target),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                prompt,
                style: TextStyle(
                  color: p.textMuted,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                action,
                style: TextStyle(
                  color: p.accent,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 3),
              Icon(Icons.arrow_forward_rounded, size: 15, color: p.accent),
            ],
          ),
        ),
      ),
    );
  }
}
