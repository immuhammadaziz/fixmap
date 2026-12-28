import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import '../core/theme.dart';
import '../models/issue.dart';
import '../services/fixmap_store.dart';
import 'issue_detail_screen.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key, required this.store});

  final FixMapStore store;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _noteCtrl = TextEditingController();
  IssueCategory _category = IssueCategory.pothole;
  int _severity = 3;
  LatLng _pin = const LatLng(41.358, 69.288);
  String? _photoName;
  Uint8List? _photoBytes;
  bool _busy = false;
  ({IssueCategory category, int severity, double confidence})? _aiHint;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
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
    if (!widget.store.isInsidePilot(_pin.latitude, _pin.longitude)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.store.s.outsidePilot)),
      );
      return;
    }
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
          const SnackBar(content: Text('Saved offline. Will send when back online.')),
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
    final inside = widget.store.isInsidePilot(_pin.latitude, _pin.longitude);
    final nearby = widget.store.findNearbyDuplicates(_pin.latitude, _pin.longitude, _category);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Emergency banner
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: FixMapColors.amber.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: FixMapColors.amber.withValues(alpha: 0.4)),
          ),
          child: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: FixMapColors.amber, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(s.emergencyBanner, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Header + offline switch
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
              label: Text(widget.store.offlineMode ? 'Offline (queued)' : 'Offline mode'),
              selected: widget.store.offlineMode,
              onSelected: (v) => widget.store.setOfflineMode(v),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // 3-step progress rail
        Row(
          children: [
            _StepPill(num: '1', label: 'Photo', done: _photoName != null, active: _photoName == null),
            const SizedBox(width: 8),
            _StepPill(num: '2', label: 'Location', done: inside, active: _photoName != null && !inside),
            const SizedBox(width: 8),
            _StepPill(num: '3', label: 'Details', done: false, active: _photoName != null && inside),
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
                      '${widget.store.outbox.length} queued offline report(s)',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  FilledButton(
                    onPressed: widget.store.offlineMode ? null : () => widget.store.flushOutbox(),
                    child: const Text('Sync now'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Step 1: Photo
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('1. Photo', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _pickPhoto,
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: Text(_photoName ?? 'Choose street photo'),
                ),
                if (_aiHint != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Suggested: ${s.categoryName(_aiHint!.category)} · Severity ${_aiHint!.severity}/5 (${(_aiHint!.confidence * 100).round()}%)',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Step 2: Location pin picker
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('2. Location', style: theme.textTheme.titleMedium),
                    Text(
                      inside ? s.insidePilot : s.outsidePilot,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: inside ? FixMapColors.green : FixMapColors.red,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    height: 210,
                    child: FlutterMap(
                      options: MapOptions(
                        initialCenter: _pin,
                        initialZoom: 13.5,
                        onTap: (_, pt) => setState(() => _pin = pt),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: theme.brightness == Brightness.dark
                              ? 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png'
                              : 'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png',
                          subdomains: const ['a', 'b', 'c', 'd'],
                          userAgentPackageName: 'uz.fixmap.app',
                        ),
                        if (widget.store.boundary.isNotEmpty)
                          PolygonLayer(
                            polygons: [
                              Polygon(
                                points: widget.store.boundary,
                                color: theme.colorScheme.primary.withValues(alpha: 0.05),
                                borderColor: theme.colorScheme.primary,
                                borderStrokeWidth: 2,
                              ),
                            ],
                          ),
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
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tap map to move pin · ${_pin.latitude.toStringAsFixed(5)}, ${_pin.longitude.toStringAsFixed(5)}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Nearby duplicate check
        if (nearby.isNotEmpty) ...[
          Card(
            color: FixMapColors.amber.withValues(alpha: 0.08),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Nearby reports (${nearby.length})', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 6),
                  ...nearby.take(2).map(
                        (dup) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text('${dup.publicRef} · ${s.categoryName(dup.category)}'),
                          subtitle: Text(dup.address),
                          trailing: OutlinedButton(
                            onPressed: dup.confirmedByMe ? null : () => widget.store.confirmIssue(dup.id),
                            child: Text(dup.confirmedByMe ? 'Confirmed' : '+1 Confirm'),
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Step 3: Category, severity & note
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('3. Details', style: theme.textTheme.titleMedium),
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
                    const Text('Severity', style: TextStyle(fontWeight: FontWeight.w700)),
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
                TextField(
                  controller: _noteCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    hintText: 'Note (optional)',
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.colorScheme.secondary,
                    foregroundColor: theme.colorScheme.onSecondary,
                  ),
                  onPressed: _busy ? null : _submit,
                  child: Text(_busy ? 'Sending…' : (widget.store.offlineMode ? 'Save offline' : s.submitReport)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StepPill extends StatelessWidget {
  const _StepPill({required this.num, required this.label, required this.done, required this.active});

  final String num;
  final String label;
  final bool done;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final border = done
        ? FixMapColors.green
        : active
            ? theme.colorScheme.primary
            : theme.colorScheme.outline;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: border),
        ),
        child: Text(
          '$num. $label',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: done ? FixMapColors.green : theme.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
