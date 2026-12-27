import 'package:material_ui/material_ui.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../models/issue.dart';

class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.status, required this.s});

  final IssueStatus status;
  final S s;

  Color _color(BuildContext context) {
    return switch (status.publicCode) {
      'REPORTED' => FixMapColors.amber,
      'ASSIGNED' => FixMapColors.blue,
      'FIXED' => FixMapColors.green,
      'REJECTED' => FixMapColors.red,
      _ => Theme.of(context).colorScheme.primary,
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = _color(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.withValues(alpha: 0.65)),
      ),
      child: Text(
        s.statusName(status).toUpperCase(),
        style: TextStyle(
          color: c,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class ScoreBar extends StatelessWidget {
  const ScoreBar({super.key, required this.score, required this.color});

  final int score;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final pct = (score.clamp(0, 100)) / 100.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
        value: pct,
        minHeight: 5,
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        valueColor: AlwaysStoppedAnimation<Color>(color),
      ),
    );
  }
}

class PriorityTallyCard extends StatelessWidget {
  const PriorityTallyCard({super.key, required this.breakdown, required this.s});

  final ScoreBreakdown breakdown;
  final S s;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Priority score', style: theme.textTheme.titleMedium),
                Text(
                  '${breakdown.total}/100',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: theme.colorScheme.secondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _FactorRow(label: 'Severity (×12, max 60)', pts: breakdown.severityPoints, max: 60),
            _FactorRow(label: 'Confirmations (×4, max 20)', pts: breakdown.confirmPoints, max: 20),
            _FactorRow(
              label: breakdown.nearestPlaceName != null
                  ? 'Near ${breakdown.nearestPlaceName} (${breakdown.nearestPlaceDistanceM?.round()} m)'
                  : 'Near school or hospital (+14)',
              pts: breakdown.nearPlacePoints,
              max: 14,
            ),
            _FactorRow(label: 'Days open (max 6)', pts: breakdown.agePoints, max: 6),
          ],
        ),
      ),
    );
  }
}

class _FactorRow extends StatelessWidget {
  const _FactorRow({required this.label, required this.pts, required this.max});

  final String label;
  final int pts;
  final int max;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: Text(label, style: theme.textTheme.bodySmall)),
              Text('+$pts/$max', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: max == 0 ? 0 : (pts / max).clamp(0.0, 1.0),
              minHeight: 5,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class BeforeAfterSlider extends StatefulWidget {
  const BeforeAfterSlider({
    super.key,
    required this.category,
    required this.beforeLabel,
    required this.afterLabel,
  });

  final IssueCategory category;
  final String beforeLabel;
  final String afterLabel;

  @override
  State<BeforeAfterSlider> createState() => _BeforeAfterSliderState();
}

class _BeforeAfterSliderState extends State<BeforeAfterSlider> {
  double _split = 0.5;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Before / After', style: theme.textTheme.titleMedium),
                Text('${(_split * 100).round()}%', style: theme.textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 170,
                width: double.infinity,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    return Stack(
                      children: [
                        // After layer
                        Container(
                          width: w,
                          height: 170,
                          color: FixMapColors.green.withValues(alpha: 0.14),
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Icon(Icons.verified_outlined, color: FixMapColors.green, size: 32),
                              const SizedBox(height: 6),
                              Text(widget.afterLabel, style: const TextStyle(fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                        // Before layer clipped by _split
                        ClipRect(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            widthFactor: _split,
                            child: Container(
                              width: w,
                              height: 170,
                              color: widget.category.color.withValues(alpha: 0.16),
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(widget.category.icon, color: widget.category.color, size: 32),
                                  const SizedBox(height: 6),
                                  Text(widget.beforeLabel, style: const TextStyle(fontWeight: FontWeight.w700)),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // Divider handle
                        Positioned(
                          left: (w * _split - 1).clamp(0, w - 2),
                          top: 0,
                          bottom: 0,
                          child: Container(width: 2, color: theme.colorScheme.primary),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            Slider(
              value: _split,
              onChanged: (v) => setState(() => _split = v),
            ),
          ],
        ),
      ),
    );
  }
}
