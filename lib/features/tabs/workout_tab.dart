import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/exercise_frames.dart';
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
  final ScrollController _planScrollController = ScrollController();

  late Future<List<Exercise>> _future = ExerciseRepository.load();
  String _group = 'All';
  bool _bodyOnly = false;
  String _query = '';

  AppPalette get p => context.pal;

  @override
  void dispose() {
    _searchController.dispose();
    _planScrollController.dispose();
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
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.only(top: 12),
                  sliver: SliverToBoxAdapter(child: _chips()),
                ),
                if (showTopSections) ...[
                  SliverPadding(
                    padding: const EdgeInsets.only(top: 20),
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
                    child: _sectionTitle(libraryTitle),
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
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate((context, i) {
                        final ex = filtered[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _ExerciseCard(
                            exercise: ex,
                            inToday: plan.contains(ex.id),
                            isFav: favs.contains(ex.id),
                          ),
                        );
                      }, childCount: filtered.length),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: math.max(
                      120.0,
                      MediaQuery.viewInsetsOf(context).bottom + 24,
                    ),
                  ),
                ),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: isDark ? p.surfaceHigh : p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.track),
      ),
      child: Row(
        children: [
          AnimatedScale(
            scale: _query.isNotEmpty ? 1.12 : 1.0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutBack,
            child: Icon(
              _query.isNotEmpty
                  ? IconsaxPlusBold.search_normal_1
                  : IconsaxPlusLinear.search_normal_1,
              size: 19,
              color: _query.isNotEmpty ? p.accent : p.textMuted,
            ),
          ),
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
        clipBehavior: Clip.none,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20),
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
          border: selected ? null : Border.all(color: p.track),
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
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.accent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.add_rounded,
                        size: 19,
                        color: p.onAccent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (routines.isNotEmpty) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 136,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(28, 2, 20, 2),
                  itemCount: routines.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, i) =>
                      _customRoutineCard(routines[i], all),
                ),
              ),
            ],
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
        width: 248,
        height: 132,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: doneToday ? p.accent.withValues(alpha: 0.5) : p.track,
            width: doneToday ? 1.3 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    routine.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                if (doneToday) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: p.accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Done',
                      style: TextStyle(
                        color: p.accent,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: p.surfaceHigh,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${routine.items.length} ex  •  ${routine.totalSets} sets',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                PressScale(
                  scale: 0.88,
                  onTap: () {
                    SettingsStore.hapticSelection();
                    launchRoutineWithConfirm(context, routine);
                  },
                  child: Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: doneToday ? p.surfaceHigh : p.accent,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      doneToday
                          ? Icons.check_rounded
                          : Icons.play_arrow_rounded,
                      size: 17,
                      color: doneToday ? p.accent : p.onAccent,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _readyPlansSection(List<HomePlan> plans) {
    final screenW = MediaQuery.sizeOf(context).width.clamp(320.0, 480.0);
    // Right side thoda peek dikhane ke liye card width + left offset balance
    final cardWidth = (screenW - 64).clamp(276.0, 344.0);
    const cardHeight = 222.0;
    const gap = 12.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: cardHeight + 4,
          child: ListView.separated(
            controller: _planScrollController,
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(28, 2, 20, 2),
            itemCount: plans.length,
            separatorBuilder: (_, _) => const SizedBox(width: gap),
            itemBuilder: (context, i) => _featuredPlanCard(
              plans[i],
              width: cardWidth,
              height: cardHeight,
            ),
          ),
        ),
        if (plans.length > 1) ...[
          const SizedBox(height: 10),
          _planDots(plans.length, cardWidth + gap),
        ],
      ],
    );
  }

  Widget _planDots(int count, double stepWidth) {
    return AnimatedBuilder(
      animation: _planScrollController,
      builder: (context, _) {
        final offset = _planScrollController.hasClients
            ? _planScrollController.offset
            : 0.0;
        final active = (offset / stepWidth).round().clamp(0, count - 1);

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(count, (i) {
            final isOn = i == active;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: isOn ? 20 : 6,
              height: 5,
              decoration: BoxDecoration(
                color: isOn ? p.accent : p.textDim.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(999),
              ),
            );
          }),
        );
      },
    );
  }

  Widget _featuredPlanCard(
    HomePlan plan, {
    required double width,
    required double height,
  }) {
    final cover = plan.exercises.isEmpty || plan.exercises.first.imageUrls.isEmpty
        ? null
        : plan.exercises.first.imageUrls.first;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PressScale(
      scale: 0.97,
      onTap: () {
        SettingsStore.hapticSelection();
        showHomePlanSheet(context, plan);
      },
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(24),
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: p.track),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ExerciseImage(url: cover, cacheWidth: 520),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: isDark ? const [0.0, 0.42, 1.0] : const [0.0, 0.50, 1.0],
                  colors: isDark
                      ? [
                          Colors.black.withValues(alpha: 0.20),
                          Colors.black.withValues(alpha: 0.35),
                          Colors.black.withValues(alpha: 0.90),
                        ]
                      : [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.14),
                          Colors.black.withValues(alpha: 0.74),
                        ],
                ),
              ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.56)
                      : Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '~${plan.approxMinutes} min',
                  style: TextStyle(
                    color: isDark ? Colors.white : p.textPrimary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 14,
              bottom: 14,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          plan.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          plan.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Open',
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: Colors.black,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String name) {
    return Text(
      name.toUpperCase(),
      style: TextStyle(
        color: p.textMuted,
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
      ),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final thumb = exercise.imageUrls.isEmpty ? null : exercise.imageUrls.first;

    return PressScale(
      scale: 0.97,
      onTap: () => showExerciseDetail(context, exercise),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: 196,
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(24),
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: inToday ? p.accent.withValues(alpha: 0.6) : p.track,
            width: inToday ? 1.4 : 1.0,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ExerciseImage(url: thumb, cacheWidth: 520),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: isDark ? const [0.0, 0.42, 1.0] : const [0.0, 0.50, 1.0],
                  colors: isDark
                      ? [
                          Colors.black.withValues(alpha: 0.18),
                          Colors.black.withValues(alpha: 0.35),
                          Colors.black.withValues(alpha: 0.90),
                        ]
                      : [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.14),
                          Colors.black.withValues(alpha: 0.74),
                        ],
                ),
              ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: GestureDetector(
                onTap: () {
                  SettingsStore.hapticSelection();
                  ExerciseStore.toggleFavorite(exercise.id);
                },
                child: Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.black.withValues(alpha: 0.48)
                        : Colors.white.withValues(alpha: 0.92),
                    shape: BoxShape.circle,
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    switchInCurve: Curves.elasticOut,
                    transitionBuilder: (child, anim) =>
                        ScaleTransition(scale: anim, child: child),
                    child: Icon(
                      isFav ? IconsaxPlusBold.heart : IconsaxPlusLinear.heart,
                      key: ValueKey<bool>(isFav),
                      size: 16,
                      color: isFav
                          ? const Color(0xFFFF4D67)
                          : (isDark ? Colors.white : p.textPrimary),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 14,
              bottom: 14,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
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
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.2,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          exercise.equipmentLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  PressScale(
                    scale: 0.9,
                    onTap: () {
                      SettingsStore.hapticSelection();
                      ExerciseStore.toggleToday(exercise.id);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: inToday
                            ? p.accent
                            : (isDark
                                ? Colors.white.withValues(alpha: 0.2)
                                : Colors.white.withValues(alpha: 0.92)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        transitionBuilder: (child, anim) =>
                            ScaleTransition(scale: anim, child: child),
                        child: Icon(
                          inToday ? Icons.check_rounded : Icons.add_rounded,
                          key: ValueKey<bool>(inToday),
                          size: 20,
                          color: inToday
                              ? p.onAccent
                              : (isDark ? Colors.white : p.textPrimary),
                        ),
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
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Container(
                    height: 196,
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                ),
                childCount: 4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
