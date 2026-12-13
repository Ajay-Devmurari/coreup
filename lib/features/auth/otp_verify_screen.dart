import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/press_scale.dart';
import '../../data/auth_service.dart';
import '../../data/auth_validator.dart';
import '../../data/settings_store.dart';
import 'auth_widgets.dart';

class OtpVerifyScreen extends StatefulWidget {
  final String email;
  final OtpType type;

  const OtpVerifyScreen({
    super.key,
    required this.email,
    required this.type,
  });

  @override
  State<OtpVerifyScreen> createState() => _OtpVerifyScreenState();
}

class _OtpVerifyScreenState extends State<OtpVerifyScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final TextEditingController _otpCtrl = TextEditingController();
  final FocusNode _otpFocus = FocusNode();
  final TextEditingController _passCtrl = TextEditingController();
  final FocusNode _passFocus = FocusNode();
  final TextEditingController _confirmCtrl = TextEditingController();
  final FocusNode _confirmFocus = FocusNode();

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  )..repeat(reverse: true);

  Timer? _resendTimer;
  int _secondsLeft = 30;
  int _shakeCount = 0;
  bool _otpFailed = false;
  ButtonPhase _phase = ButtonPhase.idle;
  bool _resetPasswordStage = false;
  bool _resending = false;
  bool _wasPaused = false;
  final DepthPushController _depthCtrl = DepthPushController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startResendTimer();
    _otpFocus.addListener(() {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reopenKeyboard();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _wasPaused = true;
      return;
    }
    if (state == AppLifecycleState.resumed &&
        _wasPaused &&
        !_resetPasswordStage &&
        _phase == ButtonPhase.idle) {
      _wasPaused = false;
      // Android closes the IME connection when switching to Gmail while
      // FocusNode.hasFocus stays true; reset focus once after app switch.
      Future<void>.delayed(const Duration(milliseconds: 140), () {
        if (mounted && !_resetPasswordStage && _phase == ButtonPhase.idle) {
          _reopenKeyboard(forceResetFocus: true);
        }
      });
    }
  }

  void _reopenKeyboard({bool forceResetFocus = false}) {
    if (!mounted || _resetPasswordStage || _phase != ButtonPhase.idle) return;
    if (forceResetFocus && _otpFocus.hasFocus) {
      _otpFocus.unfocus();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _resetPasswordStage || _phase != ButtonPhase.idle) {
          return;
        }
        _otpFocus.requestFocus();
        SystemChannels.textInput.invokeMethod<void>('TextInput.show');
      });
      return;
    }
    _otpFocus.requestFocus();
    SystemChannels.textInput.invokeMethod<void>('TextInput.show');
  }

  @override
  void dispose() {
    dismissAuthToast();
    WidgetsBinding.instance.removeObserver(this);
    _depthCtrl.dispose();
    _resendTimer?.cancel();
    _intro.dispose();
    _pulse.dispose();
    _otpCtrl.dispose();
    _otpFocus.dispose();
    _passCtrl.dispose();
    _passFocus.dispose();
    _confirmCtrl.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    setState(() => _secondsLeft = 30);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        t.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft -= 1);
      }
    });
  }

  void _fail(String msg, {FocusNode? focus}) {
    SettingsStore.hapticMedium();
    setState(() {
      _phase = ButtonPhase.idle;
      _otpFailed = !_resetPasswordStage;
      _shakeCount += 1;
    });
    focus?.requestFocus();
    showAuthToast(context, message: msg);
  }

  Future<void> _verifyOtp() async {
    if (_phase != ButtonPhase.idle) return;
    final code = _otpCtrl.text.trim();
    if (code.length != 6) {
      _fail('Enter the 6-digit code sent to your email.');
      return;
    }

    dismissAuthToast();
    SettingsStore.hapticSelection();
    setState(() {
      _phase = ButtonPhase.loading;
      _otpFailed = false;
    });

    final res = await AuthService.verifyEmailOtp(
      email: widget.email,
      code: code,
      type: widget.type,
    );
    if (!mounted) return;

    if (!res.ok) {
      _fail(res.error ?? 'Invalid code. Try again.');
      return;
    }

    SettingsStore.hapticHeavy();
    setState(() => _phase = ButtonPhase.success);
    await Future<void>.delayed(const Duration(milliseconds: 520));
    if (!mounted) return;

    if (widget.type == OtpType.recovery) {
      await _depthCtrl.trigger(
        forward: true,
        applyChange: () {
          if (!mounted) return;
          setState(() {
            _resetPasswordStage = true;
            _phase = ButtonPhase.idle;
            _otpFailed = false;
          });
          _intro.forward(from: 0);
        },
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _passFocus.requestFocus();
      });
      return;
    }

    _goNext();
  }

  Future<void> _saveNewPassword() async {
    if (_phase != ButtonPhase.idle) return;
    final pass = _passCtrl.text;
    final confirm = _confirmCtrl.text;
    final passErr = AuthValidator.validatePassword(pass, isSignUp: true);
    if (passErr != null) {
      _fail(passErr, focus: _passFocus);
      return;
    }
    final confirmErr = confirm.isEmpty
        ? 'Please confirm your password.'
        : (pass != confirm ? 'Passwords do not match.' : null);
    if (confirmErr != null) {
      _fail(confirmErr, focus: _confirmFocus);
      return;
    }

    FocusScope.of(context).unfocus();
    dismissAuthToast();
    SettingsStore.hapticSelection();
    setState(() => _phase = ButtonPhase.loading);

    final res = await AuthService.updatePassword(pass);
    if (!mounted) return;
    if (!res.ok) {
      _fail(res.error ?? 'Could not update password.');
      return;
    }

    SettingsStore.hapticHeavy();
    setState(() => _phase = ButtonPhase.success);
    await Future<void>.delayed(const Duration(milliseconds: 520));
    if (mounted) _goNext();
  }

  Future<void> _resend() async {
    if (_secondsLeft > 0 || _resending || _phase != ButtonPhase.idle) return;
    SettingsStore.hapticSelection();
    setState(() {
      _resending = true;
      _otpFailed = false;
    });
    final res = await AuthService.resendEmailOtp(
      email: widget.email,
      type: widget.type,
    );
    if (!mounted) return;
    setState(() => _resending = false);
    if (!res.ok) {
      _fail(res.error ?? 'Could not resend code.');
      return;
    }
    _otpCtrl.clear();
    _reopenKeyboard(forceResetFocus: true);
    _startResendTimer();
    showAuthToast(
      context,
      message: 'New 6-digit code sent to ${widget.email}',
      isError: false,
    );
  }

  Future<void> _handleBack() async {
    if (_phase == ButtonPhase.loading) return;
    dismissAuthToast();
    FocusManager.instance.primaryFocus?.unfocus();
    if (_resetPasswordStage) {
      // Recovery OTP already signed the user in; clear session if user cancels
      // before saving a new password so auth state does not stay half-logged-in.
      await AuthService.signOut();
    }
    if (mounted) Navigator.of(context).pop();
  }

  void _goNext() {
    dismissAuthToast();
    final target = SettingsStore.onboardingDone.value
        ? AppRoutes.home
        : AppRoutes.onboarding;
    Navigator.of(context).pushNamedAndRemoveUntil(target, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return PopScope(
      canPop: _phase != ButtonPhase.loading && !_resetPasswordStage,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: DepthPushLayer(
        controller: _depthCtrl,
        child: Scaffold(
          body: AnimatedAuthBackdrop(
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 12, 22, 0),
                    child: PressScale(
                      scale: 0.92,
                      onTap: _handleBack,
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
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: FadeTransition(
                            opacity: CurvedAnimation(
                              parent: _intro,
                              curve: Curves.easeOut,
                            ),
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.06),
                                end: Offset.zero,
                              ).animate(
                                CurvedAnimation(
                                  parent: _intro,
                                  curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                                ),
                              ),
                              child: _resetPasswordStage
                                  ? _passwordStep(p)
                                  : _otpStep(p),
                            ),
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
    );
  }

  Widget _otpStep(AppPalette p) {
    final code = _otpCtrl.text;
    final isRecovery = widget.type == OtpType.recovery;

    return Column(
      key: const ValueKey<String>('otp_step'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          isRecovery ? 'Enter code.' : 'Verify email.',
          style: TextStyle(
            color: p.textPrimary,
            fontSize: 34,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.8,
            height: 1.08,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'We sent a 6-digit code to ${widget.email}. Check Inbox or Spam.',
          style: TextStyle(color: p.textMuted, fontSize: 14, height: 1.4),
        ),
        const SizedBox(height: 28),
        ShakeBox(
          trigger: _shakeCount,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    IgnorePointer(
                      child: AnimatedBuilder(
                        animation: Listenable.merge([_intro, _pulse]),
                        builder: (context, _) {
                          return Row(
                            children: List.generate(6, (i) {
                              final filled = i < code.length;
                              final active = _otpFocus.hasFocus &&
                                  (i == code.length ||
                                      (code.length == 6 && i == 5));
                              final ch = filled ? code[i] : '';
                              final start = 0.08 + i * 0.08;
                              final enterT = CurvedAnimation(
                                parent: _intro,
                                curve: Interval(
                                  start,
                                  (start + 0.42).clamp(0.0, 1.0),
                                  curve: Curves.easeOutBack,
                                ),
                              ).value;
                              final glow = active ? _pulse.value : 0.0;

                              return Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    right: i == 5 ? 0 : 8,
                                  ),
                                  child: Transform.scale(
                                    scale: 0.75 + 0.25 * enterT,
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 200,
                                      ),
                                      curve: Curves.easeOutCubic,
                                      height: 56,
                                      transform: Matrix4.translationValues(
                                        0,
                                        active ? -3.0 : 0.0,
                                        0,
                                      ),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: filled
                                            ? p.surface
                                            : p.surfaceHigh,
                                        borderRadius: BorderRadius.circular(15),
                                        border: Border.all(
                                          color: _otpFailed
                                              ? const Color(0xFFE5484D)
                                              : (active || filled
                                                  ? p.accent
                                                  : p.track),
                                          width: active ? 1.8 : 1.0,
                                        ),
                                        boxShadow: active
                                            ? [
                                                BoxShadow(
                                                  color: p.accent.withValues(
                                                    alpha: 0.08 + 0.12 * glow,
                                                  ),
                                                  blurRadius: 12 + 4 * glow,
                                                  offset: const Offset(0, 4),
                                                ),
                                              ]
                                            : const [],
                                      ),
                                      child: AnimatedSwitcher(
                                        duration: const Duration(
                                          milliseconds: 190,
                                        ),
                                        transitionBuilder: (child, anim) =>
                                            ScaleTransition(
                                              scale: CurvedAnimation(
                                                parent: anim,
                                                curve: Curves.easeOutBack,
                                              ),
                                              child: FadeTransition(
                                                opacity: anim,
                                                child: child,
                                              ),
                                            ),
                                        child: filled
                                            ? Text(
                                                ch,
                                                key: ValueKey<String>(
                                                  'd_${i}_$ch',
                                                ),
                                                style: TextStyle(
                                                  color: p.textPrimary,
                                                  fontSize: 22,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              )
                                            : (active
                                                ? Opacity(
                                                    key: ValueKey<String>(
                                                      'cur_$i',
                                                    ),
                                                    opacity: 0.25 + 0.75 * glow,
                                                    child: Container(
                                                      width: 2.2,
                                                      height: 22,
                                                      decoration: BoxDecoration(
                                                        color: p.accent,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              2,
                                                            ),
                                                      ),
                                                    ),
                                                  )
                                                : SizedBox.shrink(
                                                    key: ValueKey<String>(
                                                      'emp_$i',
                                                    ),
                                                  )),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          );
                        },
                      ),
                    ),
                    // Top-layer transparent TextField receives taps & long-press paste
                    // directly without showing selection handles or highlights.
                    Positioned.fill(
                      child: Theme(
                        data: Theme.of(context).copyWith(
                          textSelectionTheme: const TextSelectionThemeData(
                            selectionColor: Colors.transparent,
                            selectionHandleColor: Colors.transparent,
                          ),
                        ),
                        child: TextField(
                          controller: _otpCtrl,
                          focusNode: _otpFocus,
                          enabled: _phase == ButtonPhase.idle,
                          showCursor: false,
                          cursorColor: Colors.transparent,
                          autocorrect: false,
                          enableSuggestions: false,
                          maxLength: 6,
                          keyboardType: TextInputType.number,
                          autofillHints: const [AutofillHints.oneTimeCode],
                          inputFormatters: const [_OtpPasteFormatter()],
                          style: const TextStyle(
                            color: Colors.transparent,
                            fontSize: 18,
                          ),
                          decoration: const InputDecoration(
                            counterText: '',
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(vertical: 16),
                          ),
                          onTap: () => _reopenKeyboard(forceResetFocus: false),
                          onChanged: (v) {
                            if (v.isNotEmpty) {
                              SettingsStore.hapticSelection();
                            }
                            if (_otpFailed) {
                              setState(() => _otpFailed = false);
                            } else {
                              setState(() {});
                            }
                            if (v.length == 6 && _phase == ButtonPhase.idle) {
                              _verifyOtp();
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 22),
              MorphActionButton(
                label: 'Verify code',
                phase: _phase,
                onTap: _verifyOtp,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: PressScale(
            scale: 0.95,
            onTap: (_secondsLeft > 0 || _resending) ? null : _resend,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: p.surfaceHigh.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: p.track),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_secondsLeft > 0) ...[
                    SizedBox(
                      width: 13,
                      height: 13,
                      child: CircularProgressIndicator(
                        value: _secondsLeft / 30,
                        strokeWidth: 2,
                        color: p.accent,
                        backgroundColor: p.track,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ] else if (!_resending) ...[
                    Icon(Icons.refresh_rounded, size: 15, color: p.accent),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    _resending
                        ? 'Sending new code...'
                        : (_secondsLeft > 0
                            ? 'Resend code in ${_secondsLeft}s'
                            : 'Resend 6-digit code'),
                    style: TextStyle(
                      color: (_secondsLeft > 0 || _resending)
                          ? p.textMuted
                          : p.accent,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _passwordStep(AppPalette p) {
    return Column(
      key: const ValueKey<String>('password_step'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'New password.',
          style: TextStyle(
            color: p.textPrimary,
            fontSize: 34,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.8,
            height: 1.08,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Choose a strong password for your CoreUp account.',
          style: TextStyle(color: p.textMuted, fontSize: 14, height: 1.4),
        ),
        const SizedBox(height: 28),
        ShakeBox(
          trigger: _shakeCount,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AnimatedAuthField(
                controller: _passCtrl,
                focusNode: _passFocus,
                hint: 'New password (6+ chars, A-z & 0-9)',
                icon: Icons.lock_outline_rounded,
                isPassword: true,
                onChanged: (_) => setState(() {}),
              ),
              PasswordStrengthBar(password: _passCtrl.text),
              const SizedBox(height: 12),
              AnimatedAuthField(
                controller: _confirmCtrl,
                focusNode: _confirmFocus,
                hint: 'Confirm new password',
                icon: Icons.lock_rounded,
                isPassword: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _saveNewPassword(),
              ),
              const SizedBox(height: 20),
              MorphActionButton(
                label: 'Save & Continue',
                phase: _phase,
                onTap: _saveNewPassword,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OtpPasteFormatter extends TextInputFormatter {
  const _OtpPasteFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final oldText = oldValue.text;
    final newText = newValue.text;

    var prefix = 0;
    while (prefix < oldText.length &&
        prefix < newText.length &&
        oldText[prefix] == newText[prefix]) {
      prefix++;
    }
    var suffix = 0;
    while (suffix < oldText.length - prefix &&
        suffix < newText.length - prefix &&
        oldText[oldText.length - 1 - suffix] ==
            newText[newText.length - 1 - suffix]) {
      suffix++;
    }

    final inserted = newText.substring(prefix, newText.length - suffix);
    if (inserted.length > 1) {
      final sixMatch = RegExp(r'\d{6}').firstMatch(inserted);
      if (sixMatch != null) {
        final code = sixMatch.group(0)!;
        return TextEditingValue(
          text: code,
          selection: TextSelection.collapsed(offset: code.length),
        );
      }
      final pastedDigits = inserted.replaceAll(RegExp(r'\D'), '');
      if (pastedDigits.length >= 4) {
        final code = pastedDigits.length > 6
            ? pastedDigits.substring(0, 6)
            : pastedDigits;
        return TextEditingValue(
          text: code,
          selection: TextSelection.collapsed(offset: code.length),
        );
      }
    }

    final digits = newText.replaceAll(RegExp(r'\D'), '');
    final clamped = digits.length > 6 ? digits.substring(0, 6) : digits;
    final cursor = newValue.selection.extentOffset.clamp(0, clamped.length);
    return TextEditingValue(
      text: clamped,
      selection: TextSelection.collapsed(offset: cursor),
    );
  }
}
