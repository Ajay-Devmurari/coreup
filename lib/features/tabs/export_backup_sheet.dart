import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/press_scale.dart';
import '../../data/local_store.dart';
import '../../data/session_models.dart';
import '../../data/session_store.dart';
import '../../data/settings_store.dart';

enum _ExportFormat { summary, csv, json }

Future<void> showExportSheet(BuildContext parent) {
  return showModalBottomSheet<void>(
    context: parent,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _ExportSheet(parent: parent),
  );
}

Future<void> showRestoreBackupSheet(BuildContext parent) {
  return showModalBottomSheet<void>(
    context: parent,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _RestoreBackupSheet(parent: parent),
  );
}

class _ExportSheet extends StatefulWidget {
  final BuildContext parent;

  const _ExportSheet({required this.parent});

  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  _ExportFormat _format = _ExportFormat.summary;

  String _buildContent() {
    final hist = SessionStore.history.value;
    switch (_format) {
      case _ExportFormat.summary:
        if (hist.isEmpty) {
          return 'CoreUp Workout Log\nNo workouts recorded yet.';
        }
        final buf = StringBuffer('CoreUp Workout Log (${hist.length} sessions)\n');
        for (final r in hist) {
          final d = '${r.date.day}/${r.date.month}/${r.date.year}';
          final ex = r.exercises.join(', ');
          final vol = r.volume > 0 ? ' • ${fmtKg(r.volume)} kg' : '';
          buf.writeln(
            '• $d: $ex — ${r.sets} sets, ${r.reps} reps, ${mmss(r.seconds)}$vol (${r.effort})',
          );
        }
        return buf.toString().trimRight();

      case _ExportFormat.csv:
        final buf = StringBuffer(
          'date,duration_sec,sets,reps,volume_kg,effort,exercises,prs\n',
        );
        for (final r in hist) {
          String esc(String s) => '"${s.replaceAll('"', '""')}"';
          buf.writeln(
            '${r.date.toIso8601String()},${r.seconds},${r.sets},${r.reps},'
            '${fmtKg(r.volume)},${esc(r.effort)},'
            '${esc(r.exercises.join('; '))},${esc(r.prs.join('; '))}',
          );
        }
        return buf.toString().trimRight();

      case _ExportFormat.json:
        return LocalStore.exportBackupJson();
    }
  }

  Future<void> _copy() async {
    final p = context.pal;
    final messenger = ScaffoldMessenger.maybeOf(widget.parent);
    final text = _buildContent();
    await Clipboard.setData(ClipboardData(text: text));
    SettingsStore.hapticHeavy();
    if (!mounted) return;
    Navigator.of(context).pop();
    final label = switch (_format) {
      _ExportFormat.summary => 'Summary copied to clipboard.',
      _ExportFormat.csv => 'CSV copied to clipboard.',
      _ExportFormat.json => 'Full JSON backup copied to clipboard.',
    };
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: p.surfaceHigh,
          content: Text(
            label,
            style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final maxH = MediaQuery.sizeOf(context).height * 0.82;
    final preview = _buildContent();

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
                _handle(context, p),
                const SizedBox(height: 4),
                Text(
                  'Export data',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Choose a format to copy or share.',
                  style: TextStyle(color: p.textMuted, fontSize: 12),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _pill(p, 'Summary', _ExportFormat.summary),
                    const SizedBox(width: 8),
                    _pill(p, 'CSV', _ExportFormat.csv),
                    const SizedBox(width: 8),
                    _pill(p, 'JSON Backup', _ExportFormat.json),
                  ],
                ),
                const SizedBox(height: 14),
                Flexible(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.surfaceHigh,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: SelectableText(
                        preview,
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 12,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                PressScale(
                  scale: 0.96,
                  onTap: _copy,
                  child: Container(
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.accent,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.copy_rounded, size: 18, color: p.onAccent),
                        const SizedBox(width: 8),
                        Text(
                          'Copy to clipboard',
                          style: TextStyle(
                            color: p.onAccent,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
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

  Widget _pill(AppPalette p, String label, _ExportFormat f) {
    final active = _format == f;
    return Expanded(
      child: PressScale(
        scale: 0.95,
        onTap: () {
          SettingsStore.hapticSelection();
          setState(() => _format = f);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? p.accent : p.surfaceHigh,
            borderRadius: BorderRadius.circular(12),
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
      ),
    );
  }
}

class _RestoreBackupSheet extends StatefulWidget {
  final BuildContext parent;

  const _RestoreBackupSheet({required this.parent});

  @override
  State<_RestoreBackupSheet> createState() => _RestoreBackupSheetState();
}

class _RestoreBackupSheetState extends State<_RestoreBackupSheet> {
  final TextEditingController _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text ?? '';
    if (text.isEmpty) return;
    SettingsStore.hapticSelection();
    setState(() => _c.text = text);
  }

  void _restore() {
    final p = context.pal;
    final raw = _c.text.trim();
    if (raw.isEmpty) return;

    try {
      final count = LocalStore.restoreBackupJson(raw);
      SettingsStore.hapticHeavy();
      Navigator.of(context).pop();
      ScaffoldMessenger.maybeOf(widget.parent)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: p.surfaceHigh,
            content: Text(
              'Restored backup ($count workout${count == 1 ? '' : 's'}).',
              style: TextStyle(
                color: p.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
    } catch (_) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Invalid JSON backup. Exported JSON paste karo.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      margin: EdgeInsets.fromLTRB(10, 0, 10, 10 + bottomInset),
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
              _handle(context, p),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Restore backup',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  PressScale(
                    scale: 0.94,
                    onTap: _paste,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: p.surfaceHigh,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Paste',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Paste your exported JSON backup below.',
                style: TextStyle(color: p.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _c,
                maxLines: 6,
                style: TextStyle(color: p.textPrimary, fontSize: 12),
                cursorColor: p.accent,
                decoration: InputDecoration(
                  hintText: '{ "version": 1, ... }',
                  hintStyle: TextStyle(color: p.textMuted, fontSize: 12),
                  filled: true,
                  fillColor: p.surfaceHigh,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              PressScale(
                scale: 0.96,
                onTap: _restore,
                child: Container(
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.accent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    'Restore data',
                    style: TextStyle(
                      color: p.onAccent,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _handle(BuildContext context, AppPalette p) {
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
