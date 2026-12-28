import 'package:material_ui/material_ui.dart';
import '../models/issue.dart';
import '../services/fixmap_store.dart';
import '../widgets/shared_widgets.dart';

class IssueDetailScreen extends StatelessWidget {
  const IssueDetailScreen({
    super.key,
    required this.store,
    required this.issueId,
  });

  final FixMapStore store;
  final String issueId;

  @override
  Widget build(BuildContext context) {
    final s = store.s;
    final issue = store.issues.firstWhere(
      (e) => e.id == issueId,
      orElse: () => store.issues.first,
    );
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(issue.publicRef),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(child: StatusPill(status: issue.status, s: s)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: issue.category.color,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(issue.category.icon, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.categoryName(issue.category), style: theme.textTheme.titleMedium),
                            Text(issue.address, style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(issue.note),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      Text('${s.severity}: ${issue.severity}/5', style: theme.textTheme.bodySmall),
                      Text('${s.reportsLabel}: ${issue.reportCount}', style: theme.textTheme.bodySmall),
                      if (issue.assignedCrew != null)
                        Text('${s.crewLabel}: ${issue.assignedCrew}', style: theme.textTheme.bodySmall),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (issue.hasApprovedAfter) ...[
            BeforeAfterSlider(
              category: issue.category,
              beforeLabel: issue.beforePhotoLabel ?? 'Before',
              afterLabel: issue.afterPhotoLabel ?? 'After repair',
            ),
            const SizedBox(height: 12),
          ],
          PriorityTallyCard(breakdown: issue.breakdown, s: s),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: issue.confirmedByMe ? null : () => store.confirmIssue(issue.id),
                        icon: const Icon(Icons.thumb_up_outlined, size: 18),
                        label: Text(issue.confirmedByMe ? '${s.confirmedLabel} (${issue.confirmations})' : s.confirmBtn),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => store.toggleFollow(issue.id),
                        icon: Icon(
                          issue.followedByMe ? Icons.notifications_active : Icons.notifications_none,
                          size: 18,
                        ),
                        label: Text(issue.followedByMe ? s.followingBtn : s.followBtn),
                      ),
                      if (issue.status == IssueStatus.fixed || issue.status == IssueStatus.closed)
                        OutlinedButton.icon(
                          onPressed: () => store.reopenIssue(issue.id, 'Citizen reported still broken'),
                          icon: const Icon(Icons.refresh, size: 18),
                          label: Text(s.reopenBtn),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(s.privacyNote, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
