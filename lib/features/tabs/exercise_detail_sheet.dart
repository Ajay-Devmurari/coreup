import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/exercise_frames.dart';
import '../../data/exercise_model.dart';
import '../../data/exercise_store.dart';

Future<void> showExerciseDetail(BuildContext context, Exercise exercise) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _ExerciseDetailSheet(exercise: exercise),
  );
}

class _ExerciseDetailSheet extends StatelessWidget {
  final Exercise exercise;

  const _ExerciseDetailSheet({required this.exercise});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final maxH = MediaQuery.sizeOf(context).height * 0.92;

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(28),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _SheetHandle(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 12, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        exercise.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          height: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _FavButton(id: exercise.id),
                    const SizedBox(width: 8),
                    _CircleButton(
                      icon: Icons.close_rounded,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExerciseCarousel(urls: exercise.imageUrls, height: 260),
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _Pill(text: exercise.levelLabel),
                          _Pill(text: exercise.equipmentLabel),
                          if (exercise.force != null)
                            _Pill(text: _cap(exercise.force!)),
                          if (exercise.mechanic != null)
                            _Pill(text: _cap(exercise.mechanic!)),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _label(p, 'Muscles'),
                      const SizedBox(height: 6),
                      Text(
                        exercise.muscleLabel,
                        style: TextStyle(color: p.textPrimary, fontSize: 14),
                      ),
                      if (exercise.secondaryMuscles.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Also works: ${exercise.secondaryMuscles.map(_cap).join(', ')}',
                          style: TextStyle(color: p.textMuted, fontSize: 13),
                        ),
                      ],
                      const SizedBox(height: 22),
                      _label(p, 'How to do it'),
                      const SizedBox(height: 12),
                      if (exercise.instructions.isEmpty)
                        Text(
                          'Steps are not listed for this exercise.',
                          style: TextStyle(color: p.textMuted, fontSize: 13),
                        ),
                      for (var i = 0; i < exercise.instructions.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 22,
                                child: Text(
                                  '${i + 1}',
                                  style: TextStyle(
                                    color: p.accent,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  exercise.instructions[i],
                                  style: TextStyle(
                                    color: p.textPrimary,
                                    fontSize: 14,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: _AddButton(id: exercise.id),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(AppPalette p, String text) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        color: p.textMuted,
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
      ),
    );
  }
}

// Handle: tap ya neeche drag karne par sheet band hoti hai
class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).pop(),
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) > 150) Navigator.of(context).pop();
      },
      child: SizedBox(
        width: double.infinity,
        height: 32,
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
    );
  }
}

class _FavButton extends StatelessWidget {
  final String id;

  const _FavButton({required this.id});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return ValueListenableBuilder<Set<String>>(
      valueListenable: ExerciseStore.favorites,
      builder: (context, favs, _) {
        final isFav = favs.contains(id);
        return _CircleButton(
          icon: isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          color: isFav ? p.accent : p.textPrimary,
          onTap: () => ExerciseStore.toggleFavorite(id),
        );
      },
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color? color;

  const _CircleButton({required this.icon, required this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: p.surfaceHigh, shape: BoxShape.circle),
        child: Icon(icon, size: 20, color: color ?? p.textPrimary),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  final String id;

  const _AddButton({required this.id});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return ValueListenableBuilder<Set<String>>(
      valueListenable: ExerciseStore.todayPlan,
      builder: (context, plan, _) {
        final added = plan.contains(id);
        return GestureDetector(
          onTap: () => ExerciseStore.toggleToday(id),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: added ? p.surfaceHigh : p.accent,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              added ? 'Added to today  •  Remove' : 'Add to today',
              style: TextStyle(
                color: added ? p.textPrimary : p.onAccent,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        );
      },
    );
  }
}

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

class _Pill extends StatelessWidget {
  final String text;

  const _Pill({required this.text});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: p.surfaceHigh,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: p.textPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}