import 'package:material_ui/material_ui.dart';
import '../core/geo.dart';
import '../core/theme.dart';
import '../models/issue.dart';
import '../services/fixmap_store.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.store});

  final FixMapStore store;

  @override
  Widget build(BuildContext context) {
    final s = store.s;
    final theme = Theme.of(context);
    final issues = store.issues;
    final openCount = issues.where((i) => i.status.isOpen).length;
    final fixedIssues = issues.where((i) => i.fixedAt != null).toList();
    final now = DateTime.now();
    final overdueCount = issues
        .where((i) => i.status.isOpen && i.dueAt != null && i.dueAt!.isBefore(now))
        .length;

    final repairHours = fixedIssues
        .map((i) => i.fixedAt!.difference(i.createdAt).inHours)
        .toList()
      ..sort();
    final medianHours = repairHours.isEmpty ? null : repairHours[repairHours.length ~/ 2];

    // Group recurring 120 m cells
    final cells = <String, List<Issue>>{};
    for (final i in issues) {
      final key = hotspotCellKey(i.lat, i.lng);
      cells.putIfAbsent(key, () => []).add(i);
    }
    final hotspots = cells.values.where((g) => g.length >= 2).toList()
      ..sort((a, b) => b.length.compareTo(a.length));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Repair statistics', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        Text('Yunusobod · Last 90 days', style: theme.textTheme.bodySmall),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _KpiCard(label: 'Open', value: '$openCount'),
            _KpiCard(label: 'Fixed', value: '${fixedIssues.length}', color: FixMapColors.green),
            _KpiCard(
              label: 'Median time',
              value: medianHours == null ? '—' : '${(medianHours / 24).toStringAsFixed(1)} d',
            ),
            _KpiCard(
              label: 'Overdue',
              value: '$overdueCount',
              color: overdueCount > 0 ? FixMapColors.red : null,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('By category', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                ...IssueCategory.values.map((c) {
                  final list = issues.where((i) => i.category == c).toList();
                  final open = list.where((i) => i.status.isOpen).length;
                  final fixed = list.where((i) => i.fixedAt != null).length;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Icon(c.icon, size: 18, color: c.color),
                        const SizedBox(width: 8),
                        Expanded(child: Text(s.categoryName(c), style: const TextStyle(fontWeight: FontWeight.w600))),
                        Text('Open: $open', style: theme.textTheme.bodySmall),
                        const SizedBox(width: 12),
                        Text('Fixed: $fixed', style: const TextStyle(color: FixMapColors.green, fontWeight: FontWeight.w700, fontSize: 12.5)),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Recurring locations (120 m cells)', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                if (hotspots.isEmpty)
                  Text('No recurring clusters yet.', style: theme.textTheme.bodySmall)
                else
                  ...hotspots.take(6).map((g) {
                    final first = g.first;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(first.category.icon, color: first.category.color),
                      title: Text('${first.address} (${g.length} reports)'),
                      subtitle: Text('Latest: ${first.publicRef} · Score ${first.score}/100'),
                    );
                  }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 165,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label.toUpperCase(), style: theme.textTheme.bodySmall),
              const SizedBox(height: 6),
              Text(
                value,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: color ?? theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
