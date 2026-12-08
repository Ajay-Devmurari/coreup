import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/exercise_frames.dart';
import '../../data/exercise_model.dart';
import '../../data/exercise_repository.dart';
import '../../data/exercise_store.dart';
import '../session/today_plan_sheet.dart';
import 'exercise_detail_sheet.dart';

class WorkoutTab extends StatefulWidget {
  const WorkoutTab({super.key});

  @override
  State<WorkoutTab> createState() => _WorkoutTabState();
}

class _WorkoutTabState extends State<WorkoutTab> {
  static const List<String> _groups = [
    'All',
    'Favorites',
    'Chest',
    'Back',
    'Legs',
    'Core',
    'Arms',
    'Shoulders',
  ];

  static const List<String> _sectionOrder = [
    'Chest',
    'Back',
    'Legs',
    'Core',
    'Arms',
    'Shoulders',
    'Other',
  ];

  late Future<List<Exercise>> _future = ExerciseRepository.load();
  String _group = 'All';
  bool _bodyOnly = false;
  String _query = '';

  AppPalette get p => context.pal;

  void _retry() {
    setState(() => _future = ExerciseRepository.load());
  }

  List<Exercise> _apply(List<Exercise> all, Set<String> favs) {
    final q = _query.trim().toLowerCase();

    return all.where((ex) {
      if (_bodyOnly && !ex.bodyOnly) return false;
      if (_group == 'Favorites' && !favs.contains(ex.id)) return false;
      if (_group != 'All' && _group != 'Favorites' && ex.group != _group) {
        return false;
      }
      if (q.isNotEmpty &&
          !ex.name.toLowerCase().contains(q) &&
          !ex.muscleLabel.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();
  }

  Map<String, List<Exercise>> _sections(List<Exercise> items) {
    final map = <String, List<Exercise>>{};
    for (final ex in items) {
      map.putIfAbsent(ex.group, () => []).add(ex);
    }
    return {
      for (final g in _sectionOrder)
        if (map.containsKey(g)) g: map[g]!,
    };
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: FutureBuilder<List<Exercise>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError && !snap.hasData) return _errorView();
          if (!snap.hasData) return _skeleton();

          final all = snap.data!;

          return ValueListenableBuilder<Set<String>>(
            valueListenable: ExerciseStore.favorites,
            builder: (context, favs, _) {
              return ValueListenableBuilder<Set<String>>(
                valueListenable: ExerciseStore.todayPlan,
                builder: (context, plan, _) {
                  final sections = _sections(_apply(all, favs));

                  return CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _searchRow(plan.length),
                              const SizedBox(height: 14),
                              _chips(),
                            ],
                          ),
                        ),
                      ),
                      if (sections.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Text(
                              'No exercises found',
                              style: TextStyle(
                                color: p.textMuted,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      for (final entry in sections.entries) ...[
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
                          sliver: SliverToBoxAdapter(
                            child: _sectionTitle(entry.key, entry.value.length),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          sliver: SliverGrid(
                            gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 0.74,
                            ),
                            delegate: SliverChildBuilderDelegate(
                                  (context, i) {
                                final ex = entry.value[i];
                                return _ExerciseCard(
                                  exercise: ex,
                                  inToday: plan.contains(ex.id),
                                  isFav: favs.contains(ex.id),
                                );
                              },
                              childCount: entry.value.length,
                            ),
                          ),
                        ),
                      ],
                      const SliverToBoxAdapter(child: SizedBox(height: 120)),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _searchRow(int planCount) {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: p.surfaceHigh,
              borderRadius: BorderRadius.circular(16),
            ),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              style: TextStyle(color: p.textPrimary, fontSize: 14),
              cursorColor: p.accent,
              decoration: InputDecoration(
                hintText: 'Search exercise or muscle',
                hintStyle: TextStyle(color: p.textMuted),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: () => showTodayPlanSheet(context),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: planCount > 0 ? p.accent : p.surfaceHigh,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'Today $planCount',
              style: TextStyle(
                color: planCount > 0 ? p.onAccent : p.textMuted,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _chips() {
    final items = [..._groups, 'Body only'];

    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final label = items[i];
          final isBodyOnly = label == 'Body only';
          final selected =
          isBodyOnly ? _bodyOnly : (_group == label && !_bodyOnly);

          return GestureDetector(
            onTap: () => setState(() {
              if (isBodyOnly) {
                _bodyOnly = !_bodyOnly;
              } else {
                _group = label;
              }
            }),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? p.accent : p.surface,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                label,
                style: TextStyle(
                  color: selected ? p.onAccent : p.textMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _sectionTitle(String name, int count) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          name,
          style: TextStyle(
            color: p.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '$count',
          style: TextStyle(color: p.textMuted, fontSize: 13),
        ),
      ],
    );
  }

  Widget _skeleton() {
    return CustomScrollView(
      physics: const NeverScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.74,
            ),
            delegate: SliverChildBuilderDelegate(
                  (context, i) => Container(
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              childCount: 6,
            ),
          ),
        ),
      ],
    );
  }

  Widget _errorView() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Exercises could not load. Check your internet.',
            textAlign: TextAlign.center,
            style: TextStyle(color: p.textMuted, fontSize: 14),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: _retry,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: p.accent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Try again',
                style: TextStyle(
                  color: p.onAccent,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  final Exercise exercise;
  final bool inToday;
  final bool isFav;

  const _ExerciseCard({
    required this.exercise,
    required this.inToday,
    required this.isFav,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final thumb = exercise.imageUrls.isEmpty ? null : exercise.imageUrls.first;

    return GestureDetector(
      onTap: () => showExerciseDetail(context, exercise),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ExerciseImage(url: thumb, cacheWidth: 240),
                  if (inToday)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: p.accent,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          size: 13,
                          color: p.onAccent,
                        ),
                      ),
                    ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: () => ExerciseStore.toggleFavorite(exercise.id),
                      child: Container(
                        width: 32,
                        height: 32,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isFav
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 16,
                          color: isFav ? p.accent : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    exercise.levelLabel,
                    style: TextStyle(color: p.textMuted, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}