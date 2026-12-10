import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/press_scale.dart';
import '../../data/body_store.dart';
import '../../data/session_models.dart';
import '../../data/settings_store.dart';

class BodyMetricsCard extends StatelessWidget {
  const BodyMetricsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return ValueListenableBuilder<List<BodyEntry>>(
      valueListenable: BodyStore.entries,
      builder: (context, entries, _) {
        final latest = entries.isEmpty ? null : entries.last;
        final prev = entries.length < 2 ? null : entries[entries.length - 2];
        final delta = (latest != null && prev != null)
            ? latest.weightKg - prev.weightKg
            : null;

        return GlassCard(
          radius: 22,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'BODY METRICS',
                          style: TextStyle(
                            color: p.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              latest != null
                                  ? '${fmtKg(latest.weightKg)} kg'
                                  : 'Not logged yet',
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: latest != null ? 20 : 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            if (delta != null && delta.abs() >= 0.05) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: p.surfaceHigh,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${delta > 0 ? '+' : ''}${delta.toStringAsFixed(1)} kg',
                                  style: TextStyle(
                                    color: p.accent,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  PressScale(
                    scale: 0.94,
                    onTap: () {
                      SettingsStore.hapticSelection();
                      _showLogSheet(context, latest);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: p.accent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add_rounded, size: 15, color: p.onAccent),
                          const SizedBox(width: 4),
                          Text(
                            'Log',
                            style: TextStyle(
                              color: p.onAccent,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (latest != null &&
                  (latest.waistCm != null || latest.armCm != null)) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (latest.waistCm != null)
                      _tag(p, 'Waist ${fmtKg(latest.waistCm!)} cm'),
                    if (latest.armCm != null)
                      _tag(p, 'Arm ${fmtKg(latest.armCm!)} cm'),
                  ],
                ),
              ],
              if (entries.length >= 2) ...[
                const SizedBox(height: 16),
                SizedBox(
                  height: 82,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _WeightTrendPainter(
                      values: entries.map((e) => e.weightKg).toList(),
                      lineColor: p.accent,
                      trackColor: p.track,
                    ),
                  ),
                ),
              ] else if (latest == null) ...[
                const SizedBox(height: 6),
                Text(
                  'Track your weight, waist & arms over time.',
                  style: TextStyle(color: p.textMuted, fontSize: 12),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _tag(AppPalette p, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: p.surfaceHigh,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: p.textPrimary,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  void _showLogSheet(BuildContext context, BodyEntry? latest) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _BodyLogSheet(latest: latest),
    );
  }
}

class _WeightTrendPainter extends CustomPainter {
  final List<double> values;
  final Color lineColor;
  final Color trackColor;

  const _WeightTrendPainter({
    required this.values,
    required this.lineColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;

    final recent =
        values.length > 12 ? values.sublist(values.length - 12) : values;
    var minV = recent.reduce((a, b) => a < b ? a : b);
    var maxV = recent.reduce((a, b) => a > b ? a : b);
    if ((maxV - minV).abs() < 0.1) {
      minV -= 1;
      maxV += 1;
    }

    const padX = 6.0;
    const padY = 8.0;
    final w = size.width - padX * 2;
    final h = size.height - padY * 2;

    final points = <Offset>[];
    for (var i = 0; i < recent.length; i++) {
      final x = padX + (w * i) / (recent.length - 1);
      final norm = (recent[i] - minV) / (maxV - minV);
      final y = padY + h * (1 - norm);
      points.add(Offset(x, y));
    }

    // Subtle baseline
    canvas.drawLine(
      Offset(padX, size.height - padY),
      Offset(size.width - padX, size.height - padY),
      Paint()
        ..color = trackColor
        ..strokeWidth = 1,
    );

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final cur = points[i];
      final midX = (prev.dx + cur.dx) / 2;
      path.cubicTo(midX, prev.dy, midX, cur.dy, cur.dx, cur.dy);
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    for (var i = 0; i < points.length; i++) {
      final isLast = i == points.length - 1;
      canvas.drawCircle(
        points[i],
        isLast ? 4.5 : 2.5,
        Paint()..color = lineColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WeightTrendPainter old) =>
      old.values != values || old.lineColor != lineColor;
}

class _BodyLogSheet extends StatefulWidget {
  final BodyEntry? latest;

  const _BodyLogSheet({this.latest});

  @override
  State<_BodyLogSheet> createState() => _BodyLogSheetState();
}

class _BodyLogSheetState extends State<_BodyLogSheet> {
  late final TextEditingController _weight = TextEditingController(
    text: widget.latest == null ? '' : fmtKg(widget.latest!.weightKg),
  );
  late final TextEditingController _waist = TextEditingController(
    text: widget.latest?.waistCm == null ? '' : fmtKg(widget.latest!.waistCm!),
  );
  late final TextEditingController _arm = TextEditingController(
    text: widget.latest?.armCm == null ? '' : fmtKg(widget.latest!.armCm!),
  );

  @override
  void dispose() {
    _weight.dispose();
    _waist.dispose();
    _arm.dispose();
    super.dispose();
  }

  void _save() {
    final w = double.tryParse(_weight.text.trim());
    if (w == null || w <= 0 || w > 300) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Valid weight (kg) enter karo.')),
        );
      return;
    }

    final waist = double.tryParse(_waist.text.trim());
    final arm = double.tryParse(_arm.text.trim());

    SettingsStore.hapticHeavy();
    BodyStore.add(
      BodyEntry(
        date: DateTime.now(),
        weightKg: w,
        waistCm: waist != null && waist > 0 ? waist : null,
        armCm: arm != null && arm > 0 ? arm : null,
      ),
    );
    Navigator.of(context).pop();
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
              const SizedBox(height: 6),
              Text(
                'Log body metrics',
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 16),
              _numField(p, _weight, 'Weight (kg) *', autofocus: true),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _numField(p, _waist, 'Waist (cm)')),
                  const SizedBox(width: 10),
                  Expanded(child: _numField(p, _arm, 'Arm (cm)')),
                ],
              ),
              const SizedBox(height: 18),
              PressScale(
                scale: 0.96,
                onTap: _save,
                child: Container(
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.accent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    'Save entry',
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

  Widget _numField(
    AppPalette p,
    TextEditingController c,
    String label, {
    bool autofocus = false,
  }) {
    return TextField(
      controller: c,
      autofocus: autofocus,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: TextStyle(color: p.textPrimary, fontSize: 15),
      cursorColor: p.accent,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: p.textMuted, fontSize: 13),
        filled: true,
        fillColor: p.surfaceHigh,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
