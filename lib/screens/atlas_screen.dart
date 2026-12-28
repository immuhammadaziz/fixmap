import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/issue.dart';
import '../services/fixmap_store.dart';
import '../services/geolocation_service.dart';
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
  LatLng? _myLocation;
  bool _locating = false;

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

  Future<void> _locateMe() async {
    if (_locating) return;
    setState(() => _locating = true);
    final pos = await getCurrentLocation();
    if (!mounted) return;
    setState(() => _locating = false);
    if (pos != null) {
      setState(() => _myLocation = pos);
      _mapController.move(pos, 15.0);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.store.s.locationUnavailable)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store.s;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final items = _filtered;
    final hasFilters = _selectedCategory != null || _selectedStatus != null;

    final mapWidget = Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: const MapOptions(
            initialCenter: _defaultCenter,
            initialZoom: 12.2,
          ),
          children: [
            OsmTileLayer(isDark: isDark, lang: s.lang),
            if (_myLocation != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: _myLocation!,
                    width: 24,
                    height: 24,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6)],
                      ),
                    ),
                  ),
                ],
              ),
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
          top: 14,
          left: 14,
          child: Card(
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Text(
                s.issuesCount(items.length),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
            ),
          ),
        ),
        Positioned(
          left: 14,
          bottom: 16,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.secondary,
              foregroundColor: theme.colorScheme.onSecondary,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            onPressed: widget.onTapReport,
            icon: const Icon(Icons.add_location_alt_outlined, size: 18),
            label: Text(s.reportTitle),
          ),
        ),
        Positioned(
          right: 14,
          bottom: 16,
          child: Card(
            elevation: 1,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: s.zoomIn,
                  icon: const Icon(Icons.add, size: 20),
                  onPressed: () => _zoomBy(1),
                ),
                const Divider(height: 1),
                IconButton(
                  tooltip: s.zoomOut,
                  icon: const Icon(Icons.remove, size: 20),
                  onPressed: () => _zoomBy(-1),
                ),
                const Divider(height: 1),
                IconButton(
                  tooltip: _locating ? s.locating : s.myLocation,
                  icon: _locating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          Icons.my_location,
                          size: 18,
                          color: _myLocation != null ? const Color(0xFF2563EB) : null,
                        ),
                  onPressed: _locateMe,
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
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<IssueCategory?>(
                  initialValue: _selectedCategory,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: null,
                      child: Text(s.allCategories, overflow: TextOverflow.ellipsis),
                    ),
                    ...IssueCategory.values.map(
                      (c) => DropdownMenuItem(
                        value: c,
                        child: Row(
                          children: [
                            Icon(c.icon, size: 15, color: c.color),
                            const SizedBox(width: 6),
                            Expanded(child: Text(s.categoryName(c), overflow: TextOverflow.ellipsis)),
                          ],
                        ),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() => _selectedCategory = v),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<IssueStatus?>(
                  initialValue: _selectedStatus,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: null,
                      child: Text(s.allStatuses, overflow: TextOverflow.ellipsis),
                    ),
                    ...[
                      IssueStatus.reported,
                      IssueStatus.verified,
                      IssueStatus.assigned,
                      IssueStatus.fixed,
                    ].map(
                      (st) => DropdownMenuItem(
                        value: st,
                        child: Text(s.statusName(st), overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() => _selectedStatus = v),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(s.priorityQueue, style: theme.textTheme.bodySmall),
              if (hasFilters)
                InkWell(
                  onTap: () => setState(() {
                    _selectedCategory = null;
                    _selectedStatus = null;
                  }),
                  child: Text(
                    s.clearFilters,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(s.noMatchingIssues, style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
                  itemCount: items.length.clamp(0, 20),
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
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: issue.category.color.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Icon(issue.category.icon, size: 18, color: issue.category.color),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.categoryName(issue.category),
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      issue.address,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      issue.publicRef,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  StatusPill(status: issue.status, s: s),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${issue.score}/100',
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                                  ),
                                ],
                              ),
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
              SizedBox(width: 355, child: sidebar),
              const VerticalDivider(width: 1),
              Expanded(child: mapWidget),
            ],
          );
        }
        return Column(
          children: [
            SizedBox(height: constraints.maxHeight * 0.46, child: mapWidget),
            const Divider(height: 1),
            Expanded(child: sidebar),
          ],
        );
      },
    );
  }
}
