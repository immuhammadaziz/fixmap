import 'package:material_ui/material_ui.dart';
import '../core/scoring.dart';
import '../models/issue.dart';
import '../services/fixmap_store.dart';
import '../widgets/shared_widgets.dart';
import 'issue_detail_screen.dart';

class StaffScreen extends StatefulWidget {
  const StaffScreen({super.key, required this.store});

  final FixMapStore store;

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  IssueStatus? _filterStatus;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final s = store.s;
    final theme = Theme.of(context);

    final filtered = store.issues.where((i) {
      if (_filterStatus != null && i.status != _filterStatus) return false;
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        if (!i.publicRef.toLowerCase().contains(q) && !i.address.toLowerCase().contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Compact filter + role bar
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 240,
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Search ref or street',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _query = v.trim()),
                  ),
                ),
                SizedBox(
                  width: 150,
                  child: DropdownButtonFormField<IssueStatus?>(
                    initialValue: _filterStatus,
                    decoration: const InputDecoration(isDense: true),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('All statuses')),
                      ...IssueStatus.values.map((st) => DropdownMenuItem(value: st, child: Text(st.code))),
                    ],
                    onChanged: (v) => setState(() => _filterStatus = v),
                  ),
                ),
                SizedBox(
                  width: 170,
                  child: DropdownButtonFormField<UserRole>(
                    initialValue: store.activeRole,
                    decoration: const InputDecoration(isDense: true, labelText: 'Role'),
                    items: UserRole.values
                        .map((r) => DropdownMenuItem(value: r, child: Text(r.code)))
                        .toList(),
                    onChanged: (r) {
                      if (r != null) store.setRole(r);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Dispatch / Crew Queue
            ...filtered.take(20).map((issue) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            InkWell(
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => IssueDetailScreen(store: store, issueId: issue.id),
                                ),
                              ),
                              child: Text(
                                '${issue.publicRef} · ${issue.score}/100',
                                style: const TextStyle(fontWeight: FontWeight.w800, decoration: TextDecoration.underline),
                              ),
                            ),
                            StatusPill(status: issue.status, s: s),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text('${s.categoryName(issue.category)} · ${issue.address}', style: theme.textTheme.bodySmall),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            if (issue.status == IssueStatus.reported && store.activeRole != UserRole.citizen)
                              OutlinedButton(
                                onPressed: () => store.staffTransition(issue.id, IssueStatus.verified),
                                child: const Text('Verify'),
                              ),
                            if ((issue.status == IssueStatus.reported || issue.status == IssueStatus.verified) &&
                                store.activeRole != UserRole.citizen)
                              OutlinedButton(
                                onPressed: () => store.staffTransition(
                                  issue.id,
                                  IssueStatus.assigned,
                                  crewName: 'Road Crew Alpha',
                                ),
                                child: const Text('Assign crew'),
                              ),
                            if ((issue.status == IssueStatus.assigned || issue.status == IssueStatus.inProgress) &&
                                store.activeRole != UserRole.citizen)
                              FilledButton(
                                onPressed: () {
                                  try {
                                    store.staffTransition(
                                      issue.id,
                                      IssueStatus.fixed,
                                      afterLat: issue.lat,
                                      afterLng: issue.lng,
                                    );
                                  } catch (e) {
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                                  }
                                },
                                child: const Text('Mark fixed (<50 m GPS)'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),

            // Collapsible Admin Controls & Audit Log
            if (store.activeRole == UserRole.admin || store.activeRole == UserRole.manager) ...[
              const SizedBox(height: 8),
              Card(
                child: ExpansionTile(
                  title: Text('Admin · Scoring Weights (v${store.weights.version}) & Audit Log'),
                  childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton(
                          onPressed: () => store.updateWeights(
                            ScoringWeights(
                              version: store.weights.version + 1,
                              severityPer: 14,
                              confirmPer: 4,
                              nearPlacePoints: 16,
                              nearPlaceRadiusM: 150,
                              agePerDay: 1,
                            ),
                          ),
                          child: const Text('Boost school/severity weight'),
                        ),
                        OutlinedButton(
                          onPressed: () => store.updateWeights(
                            ScoringWeights(version: store.weights.version + 1),
                          ),
                          child: const Text('Reset default weights'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text('Audit log (${store.auditLogs.length})', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 6),
                    ...store.auditLogs.take(10).map(
                          (a) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Text(
                              '${a.timestamp.toIso8601String().substring(11, 19)} · ${a.actorRole} · ${a.action} · ${a.targetRef}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
