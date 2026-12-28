import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/issue.dart';
import '../services/fixmap_store.dart';
import '../widgets/shared_widgets.dart';
import 'issue_detail_screen.dart';

class AtlasScreen extends StatefulWidget {
  const AtlasScreen({super.key, required this.store, required this.onTapReport});

  final FixMapStore store;
  final VoidCallback onTapReport;

  @override
  State<AtlasScreen> createState() => _AtlasScreenState();
}

class _AtlasScreenState extends State<AtlasScreen> {
  final _mapController = MapController();
  IssueCategory? _selectedCategory;
  IssueStatus? _selectedStatus;

  static const _defaultCenter = LatLng(41.358, 69.288);

  List<Issue> get _filtered {
    return widget.store.issues.where((i) {
      if (_selectedCategory != null && i.category != _selectedCategory) return false;
      if (_selectedStatus != null && i.status.publicCode != _selectedStatus!.publicCode) return false;
      return true;
    }).toList();
  }

  void _zoomBy(double delta) {
    final cam = _mapController.camera;
    _mapController.move(cam.center, (cam.zoom + delta).clamp(3.0, 18.0));
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store.s;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final items = _filtered;

    final mapWidget = Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: const MapOptions(
            initialCenter: _defaultCenter,
            initialZoom: 12.2,
          ),
          children: [
            OsmTileLayer(isDark: isDark),
            MarkerLayer(
              markers: items.map((issue) {
                return Marker(
                  point: issue.point,
                  width: 34,
                  height: 34,
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => IssueDetailScreen(store: widget.store, issueId: issue.id),
                      ),
                    ),
                    child: Tooltip(
                      message: '${issue.publicRef} · ${s.categoryName(issue.category)} (${issue.score}/100)',
                      child: Container(
                        decoration: BoxDecoration(
                          color: issue.category.color,
                          shape: BoxShape.circle,
                          border: Border.all(color: theme.colorScheme.surface, width: 2),
                          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                        ),
                        child: Icon(issue.category.icon, color: Colors.white, size: 17),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
        Positioned(
          top: 12,
          left: 12,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Text(
                '${items.length} issues',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ),
          ),
        ),
        Positioned(
          right: 12,
          bottom: 14,
          child: Card(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Zoom in',
                  icon: const Icon(Icons.add, size: 20),
                  onPressed: () => _zoomBy(1),
                ),
                const Divider(height: 1),
                IconButton(
                  tooltip: 'Zoom out',
                  icon: const Icon(Icons.remove, size: 20),
                  onPressed: () => _zoomBy(-1),
                ),
                const Divider(height: 1),
                IconButton(
                  tooltip: 'Reset view',
                  icon: const Icon(Icons.my_location, size: 18),
                  onPressed: () => _mapController.move(_defaultCenter, 12.2),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    final sidebar = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.secondary,
                  foregroundColor: theme.colorScheme.onSecondary,
                ),
                onPressed: widget.onTapReport,
                icon: const Icon(Icons.add_location_alt_outlined),
                label: Text(s.reportTitle),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: Text(s.allCategories),
                    selected: _selectedCategory == null,
                    onSelected: (_) => setState(() => _selectedCategory = null),
                  ),
                  ...IssueCategory.values.map((c) {
                    return ChoiceChip(
                      avatar: Icon(c.icon, size: 15, color: c.color),
                      label: Text(s.categoryName(c), style: const TextStyle(fontSize: 12.5)),
                      selected: _selectedCategory == c,
                      onSelected: (_) => setState(
                        () => _selectedCategory = _selectedCategory == c ? null : c,
                      ),
                    );
                  }),
                ],
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<IssueStatus?>(
                initialValue: _selectedStatus,
                decoration: const InputDecoration(isDense: true),
                items: [
                  const DropdownMenuItem(value: null, child: Text('All statuses')),
                  ...[
                    IssueStatus.reported,
                    IssueStatus.verified,
                    IssueStatus.assigned,
                    IssueStatus.fixed,
                  ].map((st) => DropdownMenuItem(value: st, child: Text(s.statusName(st)))),
                ],
                onChanged: (v) => setState(() => _selectedStatus = v),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Text(s.priorityQueue, style: theme.textTheme.bodySmall),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
            itemCount: items.length.clamp(0, 15),
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, idx) {
              final issue = items[idx];
              return Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => IssueDetailScreen(store: widget.store, issueId: issue.id),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(issue.publicRef, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            StatusPill(status: issue.status, s: s),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(issue.category.icon, size: 16, color: issue.category.color),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${s.categoryName(issue.category)} · ${issue.address}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                              ),
                            ),
                            Text('${issue.score}/100', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ScoreBar(score: issue.score, color: issue.category.color),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 860) {
          return Row(
            children: [
              SizedBox(width: 375, child: sidebar),
              const VerticalDivider(width: 1),
              Expanded(child: mapWidget),
            ],
          );
        }
        return Column(
          children: [
            SizedBox(height: constraints.maxHeight * 0.44, child: mapWidget),
            const Divider(height: 1),
            Expanded(child: sidebar),
          ],
        );
      },
    );
  }
}
