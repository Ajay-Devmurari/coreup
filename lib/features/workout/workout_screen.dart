import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/primary_button.dart';

class WorkoutMove {
  final String name;
  final int reps;
  final int sets;
  final String tip;

  const WorkoutMove({
    required this.name,
    required this.reps,
    required this.sets,
    required this.tip,
  });
}

// Abhi hardcoded hai. Baad me assets/data/plans.json se aayega.
const List<WorkoutMove> kTodayPlan = [
  WorkoutMove(
    name: 'Push-ups',
    reps: 10,
    sets: 3,
    tip: 'Body seedhi rakho, kamar mat jhukne do.',
  ),
  WorkoutMove(
    name: 'Squats',
    reps: 15,
    sets: 3,
    tip: 'Ghutne toe se aage na jaayein.',
  ),
  WorkoutMove(
    name: 'Glute bridge',
    reps: 12,
    sets: 2,
    tip: 'Upar aate waqt glutes ko dabao.',
  ),
];

class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key});

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  static const int _restTotal = 45;

  int _moveIndex = 0;
  int _setIndex = 1;
  int _completed = 0;
  bool _resting = false;
  bool _finished = false;
  int _restLeft = _restTotal;
  Timer? _timer;

  WorkoutMove get _move => kTodayPlan[_moveIndex];
  int get _totalSets => kTodayPlan.fold<int>(0, (sum, m) => sum + m.sets);

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _setDone() {
    HapticFeedback.mediumImpact();
    setState(() {
      _completed++;
      if (_setIndex < _move.sets) {
        _setIndex++;
      } else if (_moveIndex < kTodayPlan.length - 1) {
        _moveIndex++;
        _setIndex = 1;
      } else {
        _finished = true;
        return;
      }
      _startRest();
    });
  }

  void _startRest() {
    _timer?.cancel();
    _resting = true;
    _restLeft = _restTotal;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_restLeft <= 1) {
        t.cancel();
        _endRest();
      } else {
        setState(() => _restLeft--);
      }
    });
  }

  void _endRest() {
    _timer?.cancel();
    if (!mounted) return;
    setState(() => _resting = false);
  }

  void _addTime(int seconds) {
    setState(() => _restLeft += seconds);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              _Header(
                completed: _completed,
                total: _totalSets,
                moveLabel: '${_moveIndex + 1} / ${kTodayPlan.length}',
                onClose: () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.06),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  ),
                  child: _finished
                      ? _DoneView(
                    key: const ValueKey('done'),
                    total: _completed,
                    onBack: () => Navigator.of(context).pop(),
                  )
                      : _resting
                      ? _RestView(
                    key: ValueKey('rest-$_completed'),
                    seconds: _restLeft,
                    total: _restTotal,
                    nextName: _move.name,
                    nextSet: _setIndex,
                    nextSets: _move.sets,
                  )
                      : _WorkView(
                    key: ValueKey('work-$_moveIndex-$_setIndex'),
                    move: _move,
                    setIndex: _setIndex,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _bottomAction(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomAction() {
    if (_finished) return const SizedBox.shrink();

    if (!_resting) {
      return PrimaryButton(
        label: 'Set done',
        icon: Icons.check,
        onPressed: _setDone,
      );
    }

    return Row(
      children: [
        TextButton(
          onPressed: () => _addTime(15),
          child: const Text(
            '+15 sec',
            style: TextStyle(color: AppColors.textMuted, fontSize: 15),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: PrimaryButton(
            label: 'Skip rest',
            icon: Icons.skip_next_rounded,
            onPressed: _endRest,
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  final int completed;
  final int total;
  final String moveLabel;
  final VoidCallback onClose;

  const _Header({
    required this.completed,
    required this.total,
    required this.moveLabel,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : completed / total;

    return Row(
      children: [
        IconButton(
          onPressed: onClose,
          icon: const Icon(Icons.close, color: Colors.white),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.white10,
              color: AppColors.accent,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          moveLabel,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
      ],
    );
  }
}

class _WorkView extends StatelessWidget {
  final WorkoutMove move;
  final int setIndex;

  const _WorkView({super.key, required this.move, required this.setIndex});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'SET $setIndex OF ${move.sets}',
          style: const TextStyle(
            color: AppColors.accent,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          move.name,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 34,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          '${move.reps}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 96,
            fontWeight: FontWeight.w800,
            height: 1,
          ),
        ),
        const Text(
          'reps',
          style: TextStyle(color: AppColors.textMuted, fontSize: 18),
        ),
        const SizedBox(height: 28),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.tips_and_updates_outlined,
                color: AppColors.accent,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  move.tip,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RestView extends StatelessWidget {
  final int seconds;
  final int total;
  final String nextName;
  final int nextSet;
  final int nextSets;

  const _RestView({
    super.key,
    required this.seconds,
    required this.total,
    required this.nextName,
    required this.nextSet,
    required this.nextSets,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 240,
          height: 240,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Ring har second smoothly ghatega (jump nahi karega)
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 1.0, end: seconds / total),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOut,
                builder: (context, value, _) => SizedBox(
                  width: 240,
                  height: 240,
                  child: CircularProgressIndicator(
                    value: value,
                    strokeWidth: 12,
                    color: AppColors.accent,
                    backgroundColor: Colors.white10,
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${seconds}s',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 64,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Text(
                    'REST',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        Text(
          'Next: $nextName',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Set $nextSet of $nextSets',
          style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
        ),
      ],
    );
  }
}

class _DoneView extends StatelessWidget {
  final int total;
  final VoidCallback onBack;

  const _DoneView({super.key, required this.total, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.6, end: 1.0),
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOutBack,
          builder: (context, v, child) =>
              Transform.scale(scale: v, child: child),
          child: Container(
            width: 120,
            height: 120,
            decoration: const BoxDecoration(
              color: AppColors.accent,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_rounded, color: Colors.white, size: 64),
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Workout complete',
          style: TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '$total sets done. Kal phir aao.',
          style: const TextStyle(color: AppColors.textMuted, fontSize: 15),
        ),
        const SizedBox(height: 32),
        PrimaryButton(
          label: 'Home par jao',
          icon: Icons.home_rounded,
          onPressed: onBack,
        ),
      ],
    );
  }
}