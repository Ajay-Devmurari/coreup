import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/exercise_frames.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/press_scale.dart';
import '../../data/exercise_model.dart';
import '../../data/exercise_repository.dart';
import '../../data/exercise_store.dart';
import '../../data/home_plans.dart';
import '../../data/routine_store.dart';
import '../../data/session_store.dart';
import '../../data/settings_store.dart';
import '../routines/routine_builder_sheet.dart';
import '../session/home_plan_sheet.dart';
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

  final TextEditingController _searchController = TextEditingController();

  late Future<List<Exercise>> _future = ExerciseRepository.load();
  String _group = 'All';
  bool _bodyOnly = false;
  String _query = '';

  AppPalette get p => context.pal;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _retry() {
    setState(() => _future = ExerciseRepository.load());
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _group = 'All';
      _bodyOnly = false;
      _query = '';
    });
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
          !ex.muscleLabel.toLowerCase().contains(q) &&
          !ex.equipmentLabel.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final cached = ExerciseRepository.cached;

    return SafeArea(
      bottom: false,
      child: cached != null
          ? _content(cached)
          : FutureBuilder<List<Exercise>>(
              future: _future,
              builder: (context, snap) {
                if (snap.hasError && !snap.hasData) return _errorView();
                if (!snap.hasData) return _skeleton();
                return _content(snap.data!);
              },
            ),
    );
  }

  Widget _content(List<Exercise> all) {
    return ValueListenableBuilder<Set<String>>(
      valueListenable: ExerciseStore.favorites,
      builder: (context, favs, _) {
        return ValueListenableBuilder<Set<String>>(
          valueListenable: ExerciseStore.todayPlan,
          builder: (context, plan, _) {
            final filtered = _apply(all, favs);
            final hasFilter =
                _group != 'All' || _bodyOnly || _query.trim().isNotEmpty;
            final showTopSections =
                _group == 'All' && _query.trim().isEmpty;
            final readyPlans = showTopSections
                ? HomePlans.build(all)
                    .where((pl) => !_bodyOnly || pl.equipmentTag == 'No equipment')
                    .toList()
                : const <HomePlan>[];
            final libraryTitle = _group == 'All' ? 'Exercises' : _group;

            return CustomScrollView(
              key: const PageStorageKey<String>('workout_tab_scroll'),
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _headerRow(plan.length),
                        const SizedBox(height: 16),
                        _searchBar(),
                        const SizedBox(height: 12),
                        _chips(),
                      ],
                    ),
                  ),
                ),
                if (showTopSections) ...[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                    sliver: SliverToBoxAdapter(
                      child: _QuickWorkoutBuilder(
                        all: all,
                        bodyOnlyFilter: _bodyOnly,
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.only(top: 22),
                    sliver: SliverToBoxAdapter(
                      child: _myRoutinesSection(all),
                    ),
                  ),
                  if (readyPlans.isNotEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.only(top: 24),
                      sliver: SliverToBoxAdapter(
                        child: _readyPlansSection(readyPlans),
                      ),
                    ),
                ],
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                  sliver: SliverToBoxAdapter(
                    child: _sectionTitle(libraryTitle, filtered.length),
                  ),
                ),
                if (filtered.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _emptyView(hasFilter),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.78,
                          ),
                      delegate: SliverChildBuilderDelegate((context, i) {
                        final ex = filtered[i];
                        return _ExerciseCard(
                          exercise: ex,
                          inToday: plan.contains(ex.id),
                          isFav: favs.contains(ex.id),
                        );
                      }, childCount: filtered.length),
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 120)),
              ],
            );
          },
        );
      },
    );
  }

  Widget _headerRow(int planCount) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            'Workouts',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 28,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        PressScale(
          scale: 0.94,
          onTap: () {
            SettingsStore.hapticSelection();
            showTodayPlanSheet(context);
          },
          child: TweenAnimationBuilder<double>(
            key: ValueKey<int>(planCount),
            tween: Tween<double>(begin: planCount > 0 ? 1.1 : 1.0, end: 1.0),
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutBack,
            builder: (context, s, child) =>
                Transform.scale(scale: s, child: child),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: planCount > 0 ? p.accent : p.surfaceHigh,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    planCount > 0
                        ? Icons.play_arrow_rounded
                        : Icons.playlist_add_rounded,
                    size: 17,
                    color: planCount > 0 ? p.onAccent : p.textMuted,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Today $planCount',
                    style: TextStyle(
                      color: planCount > 0 ? p.onAccent : p.textMuted,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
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

  Widget _searchBar() {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: p.surfaceHigh,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: 20, color: p.textMuted),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _query = v),
              style: TextStyle(color: p.textPrimary, fontSize: 14),
              cursorColor: p.accent,
              decoration: InputDecoration(
                hintText: 'Search exercise, muscle, equipment',
                hintStyle: TextStyle(color: p.textMuted, fontSize: 13),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          if (_query.isNotEmpty)
            GestureDetector(
              onTap: () {
                _searchController.clear();
                setState(() => _query = '');
              },
              child: Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Icon(Icons.close_rounded, size: 18, color: p.textMuted),
              ),
            ),
        ],
      ),
    );
  }

  Widget _chips() {
    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        children: [
          _pillChip(
            label: 'No equipment',
            selected: _bodyOnly,
            icon: _bodyOnly ? Icons.check_rounded : null,
            onTap: () => setState(() => _bodyOnly = !_bodyOnly),
          ),
          for (final g in _groups) ...[
            const SizedBox(width: 8),
            _pillChip(
              label: g,
              selected: _group == g,
              onTap: () => setState(() => _group = g),
            ),
          ],
        ],
      ),
    );
  }

  Widget _pillChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    IconData? icon,
  }) {
    return GestureDetector(
      onTap: () {
        SettingsStore.hapticSelection();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? p.accent : p.surface,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: selected ? p.onAccent : p.textMuted,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected ? p.onAccent : p.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _myRoutinesSection(List<Exercise> all) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        RoutineStore.routines,
        RoutineStore.completedToday,
        SessionStore.history,
      ]),
      builder: (context, _) {
        final routines = RoutineStore.routines.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Text(
                    'MY ROUTINES',
                    style: TextStyle(
                      color: p.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const Spacer(),
                  PressScale(
                    scale: 0.9,
                    onTap: () {
                      SettingsStore.hapticSelection();
                      showRoutineBuilder(context, all);
                    },
                    child: Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.accent,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.add_rounded,
                        size: 18,
                        color: p.onAccent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (routines.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: PressScale(
                  scale: 0.98,
                  onTap: () {
                    SettingsStore.hapticSelection();
                    showRoutineBuilder(context, all);
                  },
                  child: GlassCard(
                    radius: 20,
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: p.surfaceHigh,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.tune_rounded,
                            size: 19,
                            color: p.accent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Create custom routine',
                                style: TextStyle(
                                  color: p.textPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Pick exercises, sets & reps',
                                style: TextStyle(
                                  color: p.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: p.textMuted,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SizedBox(
                height: 104,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: routines.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, i) =>
                      _customRoutineCard(routines[i], all),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _customRoutineCard(CustomRoutine routine, List<Exercise> all) {
    final doneToday = RoutineStore.isDoneToday(routine);

    return PressScale(
      scale: 0.96,
      onTap: () {
        SettingsStore.hapticSelection();
        showRoutineDetailSheet(context, routine, all);
      },
      child: Container(
        width: 204,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(20),
          border: doneToday
              ? Border.all(color: p.accent.withValues(alpha: 0.45), width: 1.2)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (doneToday)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: p.accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Done today',
                      style: TextStyle(
                        color: p.accent,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: Text(
                      '${routine.items.length} exercises  •  ${routine.totalSets} sets',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                if (doneToday) const Spacer(),
                PressScale(
                  scale: 0.88,
                  onTap: () {
                    SettingsStore.hapticSelection();
                    launchRoutineWithConfirm(context, routine);
                  },
                  child: Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: doneToday ? p.surfaceHigh : p.accent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      doneToday
                          ? Icons.check_rounded
                          : Icons.play_arrow_rounded,
                      size: 16,
                      color: doneToday ? p.accent : p.onAccent,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              routine.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
            if (doneToday) ...[
              const SizedBox(height: 2),
              Text(
                '${routine.items.length} exercises  •  ${routine.totalSets} sets',
                style: TextStyle(color: p.textMuted, fontSize: 11),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _readyPlansSection(List<HomePlan> plans) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'HOME PLANS',
            style: TextStyle(
              color: p.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 174,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: plans.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) => _planCard(plans[i]),
          ),
        ),
      ],
    );
  }

  Widget _planCard(HomePlan plan) {
    final cover = plan.exercises.isEmpty || plan.exercises.first.imageUrls.isEmpty
        ? null
        : plan.exercises.first.imageUrls.first;

    return PressScale(
      scale: 0.96,
      onTap: () {
        SettingsStore.hapticSelection();
        showHomePlanSheet(context, plan);
      },
      child: Container(
        width: 210,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 96,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ExerciseImage(url: cover, cacheWidth: 320),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.15),
                          Colors.black.withValues(alpha: 0.55),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        plan.equipmentTag,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 10,
                    bottom: 8,
                    child: Text(
                      '~${plan.approxMinutes} min',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      plan.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${plan.exercises.length} exercises  •  ${plan.subtitle}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.textMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String name, int count) {
    return Row(
      children: [
        Text(
          name.toUpperCase(),
          style: TextStyle(
            color: p.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
        const Spacer(),
        Text(
          '$count',
          style: TextStyle(
            color: p.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _emptyView(bool hasFilter) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off_rounded, size: 36, color: p.textDim),
            const SizedBox(height: 10),
            Text(
              _group == 'Favorites'
                  ? 'No favorite exercises yet'
                  : 'No exercises match your filters',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (hasFilter) ...[
              const SizedBox(height: 12),
              GestureDetector(
                onTap: _clearFilters,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: p.surfaceHigh,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    'Reset filters',
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _skeleton() {
    return _PulseSkeleton(p: p);
  }

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, size: 36, color: p.textMuted),
            const SizedBox(height: 12),
            Text(
              'Exercises could not load. Check your internet.',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.textMuted, fontSize: 14),
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: _retry,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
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

    return PressScale(
      scale: 0.96,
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
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: () {
                        SettingsStore.hapticSelection();
                        ExerciseStore.toggleFavorite(exercise.id);
                      },
                      child: Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          shape: BoxShape.circle,
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 240),
                          switchInCurve: Curves.elasticOut,
                          transitionBuilder: (child, anim) =>
                              ScaleTransition(scale: anim, child: child),
                          child: Icon(
                            isFav
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            key: ValueKey<bool>(isFav),
                            size: 15,
                            color: isFav ? p.accent : Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          exercise.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${exercise.group} • ${exercise.equipmentLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: p.textMuted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  PressScale(
                    scale: 0.9,
                    onTap: () {
                      SettingsStore.hapticSelection();
                      ExerciseStore.toggleToday(exercise.id);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: inToday ? p.accent : p.surfaceHigh,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        inToday ? Icons.check_rounded : Icons.add_rounded,
                        size: 17,
                        color: inToday ? p.onAccent : p.textPrimary,
                      ),
                    ),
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

class _PulseSkeleton extends StatefulWidget {
  final AppPalette p;

  const _PulseSkeleton({required this.p});

  @override
  State<_PulseSkeleton> createState() => _PulseSkeletonState();
}

class _PulseSkeletonState extends State<_PulseSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;

    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => Opacity(
        opacity: 0.45 + 0.45 * _c.value,
        child: child,
      ),
      child: CustomScrollView(
        physics: const NeverScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Workouts',
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: p.surfaceHigh,
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.78,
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
      ),
    );
  }
}

class _QuickWorkoutBuilder extends StatelessWidget {
  final List<Exercise> all;
  final bool bodyOnlyFilter;

  const _QuickWorkoutBuilder({
    required this.all,
    required this.bodyOnlyFilter,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return PressScale(
      scale: 0.98,
      onTap: () {
        SettingsStore.hapticSelection();
        showQuickMixSheet(context, all, initialBodyOnly: bodyOnlyFilter);
      },
      child: GlassCard(
        radius: 20,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: p.accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.auto_awesome_rounded,
                size: 19,
                color: p.accent,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Quick Mix',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    'Auto-build a 10–20 min session',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.textMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: p.accent,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(
                'Build',
                style: TextStyle(
                  color: p.onAccent,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
