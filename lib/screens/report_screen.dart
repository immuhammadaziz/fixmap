import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import '../core/theme.dart';
import '../models/issue.dart';
import '../services/fixmap_store.dart';
import '../services/geolocation_service.dart';
import '../widgets/shared_widgets.dart';
import 'issue_detail_screen.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key, required this.store});

  final FixMapStore store;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _mapController = MapController();
  final _noteCtrl = TextEditingController();
  IssueCategory _category = IssueCategory.pothole;
  int _severity = 3;
  LatLng _pin = const LatLng(41.358, 69.288);
  String? _photoName;
  Uint8List? _photoBytes;
  bool _busy = false;
  bool _locating = false;
  ({IssueCategory category, int severity, double confidence})? _aiHint;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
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
      setState(() => _pin = pos);
      _mapController.move(pos, 15.0);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.store.s.locationUnavailable)),
      );
    }
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1600);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    final suggestion = widget.store.suggestAiFromNote(_noteCtrl.text);
    setState(() {
      _photoName = picked.name;
      _photoBytes = bytes;
      _aiHint = suggestion;
      _category = suggestion.category;
      _severity = suggestion.severity;
    });
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    try {
      final created = await widget.store.submitReport(
        category: _category,
        severity: _severity,
        lat: _pin.latitude,
        lng: _pin.longitude,
        note: _noteCtrl.text,
        photoName: _photoName ?? 'Street photo',
        photoBytes: _photoBytes,
      );
      if (!mounted) return;
      if (created == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.store.s.savedOfflineMsg)),
        );
      } else {
        _noteCtrl.clear();
        setState(() {
          _photoName = null;
          _photoBytes = null;
          _aiHint = null;
        });
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => IssueDetailScreen(store: widget.store, issueId: created.id),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store.s;
    final theme = Theme.of(context);
    final nearby = widget.store.findNearbyDuplicates(_pin.latitude, _pin.longitude, _category);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.reportTitle, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                      Text(s.reportSub, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                FilterChip(
                  label: Text(widget.store.offlineMode ? s.offlineLabel : s.onlineLabel),
                  selected: widget.store.offlineMode,
                  onSelected: (v) => widget.store.setOfflineMode(v),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (widget.store.outbox.isNotEmpty) ...[
              Card(
                color: FixMapColors.green.withValues(alpha: 0.1),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.queuedOffline(widget.store.outbox.length),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      FilledButton(
                        onPressed: widget.store.offlineMode ? null : () => widget.store.flushOutbox(),
                        child: Text(s.syncNow),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // 1. Location
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(s.stepLocation, style: theme.textTheme.titleMedium),
                        Text(
                          '${_pin.latitude.toStringAsFixed(4)}, ${_pin.longitude.toStringAsFixed(4)}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        height: 220,
                        child: Stack(
                          children: [
                            FlutterMap(
                              mapController: _mapController,
                              options: MapOptions(
                                initialCenter: _pin,
                                initialZoom: 13.0,
                                onTap: (_, pt) => setState(() => _pin = pt),
                              ),
                              children: [
                                OsmTileLayer(isDark: theme.brightness == Brightness.dark, lang: s.lang),
                                MarkerLayer(
                                  markers: [
                                    Marker(
                                      point: _pin,
                                      width: 36,
                                      height: 36,
                                      child: Icon(Icons.location_pin, color: theme.colorScheme.secondary, size: 36),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Positioned(
                              right: 8,
                              bottom: 8,
                              child: Card(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: s.zoomIn,
                                      icon: const Icon(Icons.add, size: 18),
                                      onPressed: () => _zoomBy(1),
                                    ),
                                    const Divider(height: 1),
                                    IconButton(
                                      tooltip: s.zoomOut,
                                      icon: const Icon(Icons.remove, size: 18),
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
                                          : const Icon(Icons.my_location, size: 18),
                                      onPressed: _locateMe,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(s.tapMapHint, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            if (nearby.isNotEmpty) ...[
              Card(
                color: FixMapColors.amber.withValues(alpha: 0.08),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.nearbyReports(nearby.length), style: theme.textTheme.titleMedium),
                      const SizedBox(height: 6),
                      ...nearby.take(2).map(
                            (dup) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text('${dup.publicRef} · ${s.categoryName(dup.category)}'),
                              subtitle: Text(dup.address),
                              trailing: OutlinedButton(
                                onPressed: dup.confirmedByMe ? null : () => widget.store.confirmIssue(dup.id),
                                child: Text(dup.confirmedByMe ? s.confirmedLabel : s.confirmBtn),
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // 2. Category & Severity
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.stepCategorySeverity, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: IssueCategory.values.map((c) {
                        return ChoiceChip(
                          avatar: Icon(c.icon, size: 16, color: c.color),
                          label: Text(s.categoryName(c)),
                          selected: _category == c,
                          onSelected: (_) => setState(() => _category = c),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(s.severity, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text('$_severity / 5', style: const TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ),
                    Slider(
                      value: _severity.toDouble(),
                      min: 1,
                      max: 5,
                      divisions: 4,
                      label: '$_severity',
                      onChanged: (v) => setState(() => _severity = v.round()),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // 3. Photo, Note & Submit
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(s.stepPhotoNote, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _pickPhoto,
                      icon: const Icon(Icons.add_a_photo_outlined),
                      label: Text(_photoName ?? s.addPhotoOptional),
                    ),
                    if (_aiHint != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        s.suggestedLabel(s.categoryName(_aiHint!.category), _aiHint!.severity),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 10),
                    TextField(
                      controller: _noteCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(hintText: s.shortNoteHint),
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: theme.colorScheme.secondary,
                        foregroundColor: theme.colorScheme.onSecondary,
                      ),
                      onPressed: _busy ? null : _submit,
                      child: Text(_busy ? s.sending : (widget.store.offlineMode ? s.saveOffline : s.submitReport)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
