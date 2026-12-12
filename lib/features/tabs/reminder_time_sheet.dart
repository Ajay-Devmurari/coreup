import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/press_scale.dart';
import '../../data/reminder_service.dart';
import '../../data/settings_store.dart';

Future<TimeOfDay?> showReminderTimeSheet(
  BuildContext context, {
  required TimeOfDay initial,
}) {
  return showModalBottomSheet<TimeOfDay>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _ReminderTimeSheet(initial: initial),
  );
}

String formatReminderTime(int hour24, int minute, {required bool use24Hour}) {
  final mm = minute.toString().padLeft(2, '0');
  if (use24Hour) {
    return '${hour24.toString().padLeft(2, '0')}:$mm';
  }
  final suffix = hour24 >= 12 ? 'PM' : 'AM';
  final h12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  return '$h12:$mm $suffix';
}

class _ReminderTimeSheet extends StatefulWidget {
  final TimeOfDay initial;

  const _ReminderTimeSheet({required this.initial});

  @override
  State<_ReminderTimeSheet> createState() => _ReminderTimeSheetState();
}

class _ReminderTimeSheetState extends State<_ReminderTimeSheet> {
  late int _hour24 = widget.initial.hour;
  late int _minute = widget.initial.minute;
  late bool _use24Hour = SettingsStore.use24Hour.value;
  bool _dialMode = true; // true = Analog Dial Clock, false = Digital Stepper Clock
  bool _pickingHour = true;

  static const List<({String label12, String label24, int h24, int min})>
  _presets = [
    (label12: '7:00 AM', label24: '07:00', h24: 7, min: 0),
    (label12: '8:00 AM', label24: '08:00', h24: 8, min: 0),
    (label12: '6:30 PM', label24: '18:30', h24: 18, min: 30),
    (label12: '8:00 PM', label24: '20:00', h24: 20, min: 0),
  ];

  bool get _isPm => _hour24 >= 12;
  int get _hour12 => _hour24 % 12 == 0 ? 12 : _hour24 % 12;

  void _setAmPm(bool pm) {
    if (_isPm == pm) return;
    SettingsStore.hapticSelection();
    setState(() {
      _hour24 = pm ? (_hour24 % 12) + 12 : _hour24 % 12;
    });
  }

  void _stepHour(int delta) {
    SettingsStore.hapticSelection();
    setState(() {
      _hour24 = (_hour24 + delta + 24) % 24;
    });
  }

  void _stepMinute(int delta) {
    SettingsStore.hapticSelection();
    setState(() {
      _minute = (_minute + delta + 60) % 60;
    });
  }

  void _applyPreset(int h24, int min) {
    SettingsStore.hapticSelection();
    setState(() {
      _hour24 = h24;
      _minute = min;
    });
  }

  String _nextTriggerSummary() {
    final cd = ReminderService.nextCountdown(_hour24, _minute);
    final formatted = formatReminderTime(
      _hour24,
      _minute,
      use24Hour: _use24Hour,
    );
    return 'Next: ${cd.dayLabel} at $formatted (in ${cd.inLabel})';
  }

  void _handleDialInput(
    Offset localPos,
    double size, {
    required bool autoAdvance,
  }) {
    final center = Offset(size / 2, size / 2);
    final dx = localPos.dx - center.dx;
    final dy = localPos.dy - center.dy;
    final dist = math.sqrt(dx * dx + dy * dy);
    final radius = size / 2;

    var angle = math.atan2(dy, dx) + math.pi / 2;
    if (angle < 0) angle += math.pi * 2;

    if (_pickingHour) {
      final sector = (angle / (math.pi * 2) * 12).round() % 12;
      int nextH24;
      if (_use24Hour) {
        final innerR = radius * 0.52;
        final outerR = radius - 24;
        final isInner = dist < (innerR + outerR) / 2;
        nextH24 = isInner
            ? (sector == 0 ? 0 : sector + 12)
            : (sector == 0 ? 12 : sector);
      } else {
        final h12 = sector == 0 ? 12 : sector;
        nextH24 = _isPm ? (h12 == 12 ? 12 : h12 + 12) : (h12 == 12 ? 0 : h12);
      }
      if (nextH24 != _hour24) SettingsStore.hapticSelection();
      setState(() {
        _hour24 = nextH24;
        if (autoAdvance) _pickingHour = false;
      });
    } else {
      final nextMin = (angle / (math.pi * 2) * 60).round() % 60;
      if (nextMin != _minute) SettingsStore.hapticSelection();
      setState(() => _minute = nextMin);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final hourDisplay = _use24Hour
        ? _hour24.toString().padLeft(2, '0')
        : _hour12.toString().padLeft(2, '0');
    final minDisplay = _minute.toString().padLeft(2, '0');

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(28),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).pop(),
                child: SizedBox(
                  width: double.infinity,
                  height: 28,
                  child: Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: p.textDim,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Reminder time',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  _formatToggle(p),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _nextTriggerSummary(),
                style: TextStyle(
                  color: p.accent,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              // Digital readout (tapping Hour / Minute switches Dial focus)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _digitBox(
                    p,
                    text: hourDisplay,
                    selected: !_dialMode || _pickingHour,
                    onTap: () {
                      SettingsStore.hapticSelection();
                      setState(() => _pickingHour = true);
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      ':',
                      style: TextStyle(
                        color: p.textMuted,
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  _digitBox(
                    p,
                    text: minDisplay,
                    selected: !_dialMode || !_pickingHour,
                    onTap: () {
                      SettingsStore.hapticSelection();
                      setState(() => _pickingHour = false);
                    },
                  ),
                  if (!_use24Hour) ...[
                    const SizedBox(width: 12),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _amPmBtn(p, 'AM', !_isPm, () => _setAmPm(false)),
                        const SizedBox(height: 6),
                        _amPmBtn(p, 'PM', _isPm, () => _setAmPm(true)),
                      ],
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 18),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                switchInCurve: Curves.easeOutCubic,
                child: _dialMode ? _buildDial(p) : _buildDigitalControls(p),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  PressScale(
                    scale: 0.94,
                    onTap: () {
                      SettingsStore.hapticSelection();
                      setState(() => _dialMode = !_dialMode);
                    },
                    child: Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: p.surfaceHigh,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _dialMode
                                ? Icons.dialpad_rounded
                                : Icons.access_time_rounded,
                            size: 18,
                            color: p.textPrimary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _dialMode ? 'Digital' : 'Clock',
                            style: TextStyle(
                              color: p.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PressScale(
                      scale: 0.96,
                      onTap: () {
                        SettingsStore.hapticHeavy();
                        SettingsStore.use24Hour.value = _use24Hour;
                        Navigator.of(context).pop(
                          TimeOfDay(hour: _hour24, minute: _minute),
                        );
                      },
                      child: Container(
                        height: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: p.accent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          'Save time',
                          style: TextStyle(
                            color: p.onAccent,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _formatToggle(AppPalette p) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.surfaceHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _formatPill(p, '12h', !_use24Hour, () {
            SettingsStore.hapticSelection();
            setState(() => _use24Hour = false);
          }),
          _formatPill(p, '24h', _use24Hour, () {
            SettingsStore.hapticSelection();
            setState(() => _use24Hour = true);
          }),
        ],
      ),
    );
  }

  Widget _formatPill(
    AppPalette p,
    String label,
    bool active,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: active ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? p.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? p.onAccent : p.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _digitBox(
    AppPalette p, {
    required String text,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return PressScale(
      scale: 0.94,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 82,
        height: 68,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? p.accent.withValues(alpha: 0.16) : p.surfaceHigh,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? p.accent : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: selected ? p.accent : p.textPrimary,
            fontSize: 36,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }

  Widget _amPmBtn(
    AppPalette p,
    String label,
    bool active,
    VoidCallback onTap,
  ) {
    return PressScale(
      scale: 0.92,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 48,
        height: 31,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? p.accent : p.surfaceHigh,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? p.onAccent : p.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _buildDial(AppPalette p) {
    const dialSize = 236.0;
    return Center(
      key: const ValueKey<String>('dial_view'),
      child: GestureDetector(
        onTapDown: (d) =>
            _handleDialInput(d.localPosition, dialSize, autoAdvance: false),
        onTapUp: (d) =>
            _handleDialInput(d.localPosition, dialSize, autoAdvance: true),
        onPanUpdate: (d) =>
            _handleDialInput(d.localPosition, dialSize, autoAdvance: false),
        onPanEnd: (_) {
          if (_pickingHour) setState(() => _pickingHour = false);
        },
        child: SizedBox(
          width: dialSize,
          height: dialSize,
          child: CustomPaint(
            painter: _ClockDialPainter(
              palette: p,
              hour24: _hour24,
              minute: _minute,
              use24Hour: _use24Hour,
              pickingHour: _pickingHour,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDigitalControls(AppPalette p) {
    return Column(
      key: const ValueKey<String>('digital_view'),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: p.surfaceHigh,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Expanded(
                child: _stepperCol(
                  p,
                  label: 'Hour',
                  onUp: () => _stepHour(1),
                  onDown: () => _stepHour(-1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _stepperCol(
                  p,
                  label: 'Minute',
                  onUp: () => _stepMinute(1),
                  onDown: () => _stepMinute(-1),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final pr in _presets)
              PressScale(
                scale: 0.94,
                onTap: () => _applyPreset(pr.h24, pr.min),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: _hour24 == pr.h24 && _minute == pr.min
                        ? p.accent
                        : p.surfaceHigh,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    _use24Hour ? pr.label24 : pr.label12,
                    style: TextStyle(
                      color: _hour24 == pr.h24 && _minute == pr.min
                          ? p.onAccent
                          : p.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _stepperCol(
    AppPalette p, {
    required String label,
    required VoidCallback onUp,
    required VoidCallback onDown,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            color: p.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            PressScale(
              scale: 0.88,
              onTap: onDown,
              child: Container(
                width: 40,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.remove_rounded,
                  color: p.textPrimary,
                  size: 18,
                ),
              ),
            ),
            const SizedBox(width: 10),
            PressScale(
              scale: 0.88,
              onTap: onUp,
              child: Container(
                width: 40,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.add_rounded, color: p.textPrimary, size: 18),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ClockDialPainter extends CustomPainter {
  final AppPalette palette;
  final int hour24;
  final int minute;
  final bool use24Hour;
  final bool pickingHour;

  const _ClockDialPainter({
    required this.palette,
    required this.hour24,
    required this.minute,
    required this.use24Hour,
    required this.pickingHour,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()..color = palette.surfaceHigh,
    );

    final outerR = radius - 24;
    final innerR = radius * 0.52;

    // Selected hand angle & radius
    double selectedAngle;
    double selectedR;
    if (pickingHour) {
      final sector = hour24 % 12;
      selectedAngle = (sector / 12) * math.pi * 2 - math.pi / 2;
      final isInner = use24Hour && (hour24 == 0 || hour24 >= 13);
      selectedR = isInner ? innerR : outerR;
    } else {
      selectedAngle = (minute / 60) * math.pi * 2 - math.pi / 2;
      selectedR = outerR;
    }

    final tip = Offset(
      center.dx + math.cos(selectedAngle) * selectedR,
      center.dy + math.sin(selectedAngle) * selectedR,
    );

    // Hand line + center dot + tip circle
    canvas.drawLine(
      center,
      tip,
      Paint()
        ..color = palette.accent
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(center, 4.5, Paint()..color = palette.accent);
    canvas.drawCircle(tip, 17, Paint()..color = palette.accent);

    if (pickingHour) {
      for (var i = 0; i < 12; i++) {
        final angle = (i / 12) * math.pi * 2 - math.pi / 2;
        final outerVal = i == 0 ? 12 : i;
        final outerSelected = use24Hour
            ? hour24 == outerVal
            : (hour24 % 12 == 0 ? 12 : hour24 % 12) == outerVal;

        _drawNumber(
          canvas,
          center + Offset(math.cos(angle) * outerR, math.sin(angle) * outerR),
          '$outerVal',
          selected: outerSelected,
          fontSize: 13,
        );

        if (use24Hour) {
          final innerVal = i == 0 ? 0 : i + 12;
          final innerText = i == 0 ? '00' : '$innerVal';
          _drawNumber(
            canvas,
            center + Offset(math.cos(angle) * innerR, math.sin(angle) * innerR),
            innerText,
            selected: hour24 == innerVal,
            fontSize: 11,
            muted: true,
          );
        }
      }
    } else {
      for (var i = 0; i < 12; i++) {
        final mVal = i * 5;
        final angle = (i / 12) * math.pi * 2 - math.pi / 2;
        _drawNumber(
          canvas,
          center + Offset(math.cos(angle) * outerR, math.sin(angle) * outerR),
          mVal.toString().padLeft(2, '0'),
          selected: minute == mVal,
          fontSize: 13,
        );
      }
    }
  }

  void _drawNumber(
    Canvas canvas,
    Offset pos,
    String text, {
    required bool selected,
    required double fontSize,
    bool muted = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: selected
              ? palette.onAccent
              : (muted ? palette.textMuted : palette.textPrimary),
          fontSize: fontSize,
          fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _ClockDialPainter old) =>
      old.hour24 != hour24 ||
      old.minute != minute ||
      old.use24Hour != use24Hour ||
      old.pickingHour != pickingHour ||
      old.palette != palette;
}
