import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/exercise_frames.dart';
import '../../core/widgets/press_scale.dart';
import '../../data/exercise_model.dart';
import '../../data/exercise_store.dart';
import '../../data/routine_store.dart';
import '../../data/session_models.dart';
import '../../data/settings_store.dart';
import '../session/session_launcher.dart';

Future<void> showRoutineBuilder(
  BuildContext parent,
  List<Exercise> all, {
  CustomRoutine? existing,
}) {
  return showModalBottomSheet<void>(
    context: parent,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _RoutineBuilderSheet(all: all, existing: existing),
  );
}

Future<void> showRoutineDetailSheet(
  BuildContext parent,
  CustomRoutine routine,
  List<Exercise> all,
) {
  return showModalBottomSheet<void>(
    context: parent,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _RoutineDetailSheet(
      parent: parent,
      routine: routine,
      all: all,
    ),
  );
}

Future<void> launchRoutineWithConfirm(
  BuildContext context,
  CustomRoutine routine,
) async {
  if (!RoutineStore.isDoneToday(routine)) {
    await startWorkoutSession(
      context,
      customItems: routine.items,
      routineId: routine.id,
    );
    return;
  }

  final p = context.pal;
  final again = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: p.surface,
      title: Text(
        'Already completed today',
        style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w800),
      ),
      content: Text(
        'You already finished "${routine.name}" today. Want to do another round?',
        style: TextStyle(color: p.textMuted),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text('Not now', style: TextStyle(color: p.textMuted)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(
            'Start again',
            style: TextStyle(color: p.accent, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ),
  );
  if (again == true && context.mounted) {
    await startWorkoutSession(
      context,
      customItems: routine.items,
      routineId: routine.id,
    );
  }
}

class _RoutineBuilderSheet extends StatefulWidget {
  final List<Exercise> all;
  final CustomRoutine? existing;

  const _RoutineBuilderSheet({required this.all, this.existing});

  @override
  State<_RoutineBuilderSheet> createState() => _RoutineBuilderSheetState();
}

class _RoutineBuilderSheetState extends State<_RoutineBuilderSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.existing?.name ?? '',
  );
  late final List<RoutineItem> _items = List<RoutineItem>.of(
    widget.existing?.items ?? const <RoutineItem>[],
  );
  late final Map<String, Exercise> _byId = {
    for (final e in widget.all) e.id: e,
  };

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickExercises() async {
    final picked = await showModalBottomSheet<Exercise>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _ExercisePickerSheet(all: widget.all),
    );
    if (picked == null || !mounted) return;
    if (_items.any((it) => it.exerciseId == picked.id)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('${picked.name} already added.')),
        );
      return;
    }

    final timed = PlannedExercise.isTimedExercise(picked.name);
    SettingsStore.hapticSelection();
    setState(() {
      _items.add(
        RoutineItem(
          exerciseId: picked.id,
          sets: timed ? 2 : 3,
          targetReps: timed ? 30 : 10,
        ),
      );
    });
  }

  void _importToday() {
    final ids = ExerciseStore.todayPlan.value;
    if (ids.isEmpty) return;
    SettingsStore.hapticSelection();
    setState(() {
      for (final id in ids) {
        if (_items.any((it) => it.exerciseId == id)) continue;
        final timed = PlannedExercise.isTimedExercise(id);
        _items.add(
          RoutineItem(
            exerciseId: id,
            sets: timed ? 2 : 3,
            targetReps: timed ? 30 : 10,
          ),
        );
      }
    });
  }

  void _save() {
    if (_items.isEmpty) return;
    SettingsStore.hapticHeavy();
    final name = _name.text.trim().isEmpty ? 'My Routine' : _name.text.trim();
    final id = widget.existing?.id ??
        'r_${DateTime.now().microsecondsSinceEpoch}';
    RoutineStore.save(
      CustomRoutine(
        id: id,
        name: name,
        items: List<RoutineItem>.unmodifiable(_items),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxH = MediaQuery.sizeOf(context).height * 0.9;
    final canImportToday =
        widget.existing == null && ExerciseStore.todayPlan.value.isNotEmpty;

    return Container(
      margin: EdgeInsets.fromLTRB(10, 0, 10, 10 + bottomInset),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(28),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SheetHandle(p: p),
                const SizedBox(height: 4),
                Text(
                  widget.existing == null ? 'Create routine' : 'Edit routine',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _name,
                  style: TextStyle(color: p.textPrimary, fontSize: 15),
                  cursorColor: p.accent,
                  decoration: InputDecoration(
                    hintText: 'Routine name (e.g. Morning Push)',
                    hintStyle: TextStyle(color: p.textMuted, fontSize: 14),
                    filled: true,
                    fillColor: p.surfaceHigh,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    PressScale(
                      scale: 0.95,
                      onTap: _pickExercises,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: p.accent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.add_rounded, size: 17, color: p.onAccent),
                            const SizedBox(width: 6),
                            Text(
                              'Add exercise',
                              style: TextStyle(
                                color: p.onAccent,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (canImportToday)
                      PressScale(
                        scale: 0.95,
                        onTap: _importToday,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: p.surfaceHigh,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Import Today',
                            style: TextStyle(
                              color: p.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                if (_items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      'Tap "Add exercise" to build your custom split with your own sets & reps.',
                      style: TextStyle(color: p.textMuted, fontSize: 13),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const BouncingScrollPhysics(),
                      itemCount: _items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) => _itemTile(p, i),
                    ),
                  ),
                const SizedBox(height: 14),
                PressScale(
                  scale: 0.96,
                  onTap: _items.isEmpty ? null : _save,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: _items.isEmpty ? 0.4 : 1,
                    child: Container(
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.accent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        'Save routine (${_items.length})',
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
          ),
        ),
      ),
    );
  }

  Widget _itemTile(AppPalette p, int index) {
    final item = _items[index];
    final ex = _byId[item.exerciseId];
    final timed = PlannedExercise.isTimedExercise(item.exerciseId);
    final step = timed ? 5 : 1;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surfaceHigh,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (ex != null && ex.imageUrls.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: ExerciseImage(
                      url: ex.imageUrls.first,
                      cacheWidth: 120,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  item.exerciseId,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  SettingsStore.hapticSelection();
                  setState(() => _items.removeAt(index));
                },
                child: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: p.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _stepper(
                  p,
                  label: 'Sets',
                  value: '${item.sets}',
                  onMinus: item.sets > 1
                      ? () => setState(
                          () => _items[index] =
                              item.copyWith(sets: item.sets - 1),
                        )
                      : null,
                  onPlus: item.sets < 10
                      ? () => setState(
                          () => _items[index] =
                              item.copyWith(sets: item.sets + 1),
                        )
                      : null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _stepper(
                  p,
                  label: timed ? 'Sec' : 'Reps',
                  value: '${item.targetReps}',
                  onMinus: item.targetReps > step
                      ? () => setState(
                          () => _items[index] = item.copyWith(
                            targetReps: item.targetReps - step,
                          ),
                        )
                      : null,
                  onPlus: item.targetReps < (timed ? 180 : 60)
                      ? () => setState(
                          () => _items[index] = item.copyWith(
                            targetReps: item.targetReps + step,
                          ),
                        )
                      : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stepper(
    AppPalette p, {
    required String label,
    required String value,
    VoidCallback? onMinus,
    VoidCallback? onPlus,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: p.textMuted, fontSize: 11),
            ),
          ),
          const SizedBox(width: 4),
          _miniBtn(p, Icons.remove_rounded, onMinus),
          SizedBox(
            width: 26,
            child: Text(
              value,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          _miniBtn(p, Icons.add_rounded, onPlus),
        ],
      ),
    );
  }

  Widget _miniBtn(AppPalette p, IconData icon, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap == null
          ? null
          : () {
              SettingsStore.hapticSelection();
              onTap();
            },
      child: Opacity(
        opacity: onTap == null ? 0.3 : 1,
        child: Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: p.surfaceHigh,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 14, color: p.textPrimary),
        ),
      ),
    );
  }
}

class _ExercisePickerSheet extends StatefulWidget {
  final List<Exercise> all;

  const _ExercisePickerSheet({required this.all});

  @override
  State<_ExercisePickerSheet> createState() => _ExercisePickerSheetState();
}

class _ExercisePickerSheetState extends State<_ExercisePickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.all.take(60).toList()
        : widget.all
              .where(
                (e) =>
                    e.name.toLowerCase().contains(q) ||
                    e.muscleLabel.toLowerCase().contains(q),
              )
              .take(60)
              .toList();

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.78,
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(28),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            children: [
              _SheetHandle(p: p),
              TextField(
                autofocus: true,
                onChanged: (v) => setState(() => _query = v),
                style: TextStyle(color: p.textPrimary, fontSize: 14),
                cursorColor: p.accent,
                decoration: InputDecoration(
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: p.textMuted,
                    size: 20,
                  ),
                  hintText: 'Search exercise to add...',
                  hintStyle: TextStyle(color: p.textMuted, fontSize: 13),
                  filled: true,
                  fillColor: p.surfaceHigh,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final ex = filtered[i];
                    return PressScale(
                      scale: 0.98,
                      onTap: () => Navigator.of(context).pop(ex),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: p.surfaceHigh,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: SizedBox(
                                width: 44,
                                height: 44,
                                child: ExerciseImage(
                                  url: ex.imageUrls.isEmpty
                                      ? null
                                      : ex.imageUrls.first,
                                  cacheWidth: 140,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    ex.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: p.textPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    '${ex.group}  •  ${ex.equipmentLabel}',
                                    style: TextStyle(
                                      color: p.textMuted,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.add_rounded, color: p.accent, size: 20),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoutineDetailSheet extends StatelessWidget {
  final BuildContext parent;
  final CustomRoutine routine;
  final List<Exercise> all;

  const _RoutineDetailSheet({
    required this.parent,
    required this.routine,
    required this.all,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final byId = {for (final e in all) e.id: e};
    final maxH = MediaQuery.sizeOf(context).height * 0.85;
    final doneToday = RoutineStore.isDoneToday(routine);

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
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SheetHandle(p: p),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            routine.name,
                            style: TextStyle(
                              color: p.textPrimary,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${routine.items.length} exercises  •  ${routine.totalSets} sets',
                            style: TextStyle(color: p.textMuted, fontSize: 12),
                          ),
                          if (doneToday) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: p.accent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check_circle_rounded,
                                    size: 13,
                                    color: p.accent,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'Completed today',
                                    style: TextStyle(
                                      color: p.accent,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    _iconBtn(
                      p,
                      Icons.edit_rounded,
                      onTap: () {
                        Navigator.of(context).pop();
                        showRoutineBuilder(parent, all, existing: routine);
                      },
                    ),
                    const SizedBox(width: 8),
                    _iconBtn(
                      p,
                      Icons.delete_outline_rounded,
                      danger: true,
                      onTap: () {
                        SettingsStore.hapticSelection();
                        RoutineStore.delete(routine.id);
                        Navigator.of(context).pop();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const BouncingScrollPhysics(),
                    itemCount: routine.items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final item = routine.items[i];
                      final ex = byId[item.exerciseId];
                      final unit = PlannedExercise.isTimedExercise(item.exerciseId)
                          ? 'sec'
                          : 'reps';

                      return Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: p.surfaceHigh,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: SizedBox(
                                width: 46,
                                height: 46,
                                child: ExerciseImage(
                                  url: ex == null || ex.imageUrls.isEmpty
                                      ? null
                                      : ex.imageUrls.first,
                                  cacheWidth: 140,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.exerciseId,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: p.textPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${item.sets} × ${item.targetReps} $unit',
                                    style: TextStyle(
                                      color: p.textMuted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: PressScale(
                        scale: 0.96,
                        onTap: () {
                          SettingsStore.hapticSelection();
                          final added = ExerciseStore.addAllToday(
                            routine.items.map((e) => e.exerciseId),
                          );
                          Navigator.of(context).pop();
                          final msg = added > 0
                              ? 'Added $added exercise${added == 1 ? '' : 's'} from "${routine.name}" to Today.'
                              : 'All exercises from "${routine.name}" are already in Today.';
                          ScaffoldMessenger.maybeOf(parent)
                            ?..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                backgroundColor: p.surfaceHigh,
                                content: Text(
                                  msg,
                                  style: TextStyle(
                                    color: p.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            );
                        },
                        child: Container(
                          height: 52,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: p.surfaceHigh,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            'Add to Today',
                            style: TextStyle(
                              color: p.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: PressScale(
                        scale: 0.96,
                        onTap: () {
                          SettingsStore.hapticSelection();
                          Navigator.of(context).pop();
                          launchRoutineWithConfirm(parent, routine);
                        },
                        child: Container(
                          height: 52,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: p.accent,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            doneToday ? 'Repeat routine' : 'Start routine',
                            style: TextStyle(
                              color: p.onAccent,
                              fontSize: 14,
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
      ),
    );
  }

  Widget _iconBtn(
    AppPalette p,
    IconData icon, {
    required VoidCallback onTap,
    bool danger = false,
  }) {
    return PressScale(
      scale: 0.92,
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: p.surfaceHigh,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 18,
          color: danger ? const Color(0xFFE5484D) : p.textPrimary,
        ),
      ),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  final AppPalette p;

  const _SheetHandle({required this.p});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).pop(),
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) > 150) Navigator.of(context).pop();
      },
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
    );
  }
}
