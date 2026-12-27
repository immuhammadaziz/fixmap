import 'package:material_ui/material_ui.dart';
import 'core/theme.dart';
import 'screens/account_screen.dart';
import 'screens/atlas_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/report_screen.dart';
import 'screens/staff_screen.dart';
import 'services/firebase_service.dart';
import 'services/fixmap_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FixMapFirebase.init();
  final store = FixMapStore();
  await store.init();
  runApp(FixMapApp(store: store));
}

class FixMapApp extends StatelessWidget {
  const FixMapApp({super.key, required this.store});

  final FixMapStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return MaterialApp(
          title: 'FixMap · Yunusobod',
          debugShowCheckedModeBanner: false,
          themeMode: store.themeMode,
          theme: buildFixMapTheme(Brightness.light),
          darkTheme: buildFixMapTheme(Brightness.dark),
          home: FixMapShell(store: store),
        );
      },
    );
  }
}

class FixMapShell extends StatefulWidget {
  const FixMapShell({super.key, required this.store});

  final FixMapStore store;

  @override
  State<FixMapShell> createState() => _FixMapShellState();
}

class _FixMapShellState extends State<FixMapShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final s = store.s;
    final wide = MediaQuery.of(context).size.width >= 860;

    final pages = [
      AtlasScreen(store: store, onTapReport: () => setState(() => _index = 1)),
      ReportScreen(store: store),
      DashboardScreen(store: store),
      AccountScreen(store: store),
      StaffScreen(store: store),
    ];

    final destinations = [
      NavigationDestination(icon: const Icon(Icons.map_outlined), selectedIcon: const Icon(Icons.map), label: s.navMap),
      NavigationDestination(icon: const Icon(Icons.add_circle_outline), selectedIcon: const Icon(Icons.add_circle), label: s.navReport),
      NavigationDestination(icon: const Icon(Icons.bar_chart_outlined), selectedIcon: const Icon(Icons.bar_chart), label: s.navStats),
      NavigationDestination(icon: const Icon(Icons.person_outline), selectedIcon: const Icon(Icons.person), label: s.navAccount),
      NavigationDestination(icon: const Icon(Icons.engineering_outlined), selectedIcon: const Icon(Icons.engineering), label: s.navStaff),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                s.brand,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  letterSpacing: 1.1,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(s.district, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          ],
        ),
        actions: [
          PopupMenuButton<ThemeMode>(
            tooltip: 'Theme mode',
            icon: Icon(switch (store.themeMode) {
              ThemeMode.light => Icons.light_mode_outlined,
              ThemeMode.dark => Icons.dark_mode_outlined,
              ThemeMode.system => Icons.desktop_windows_outlined,
            }),
            onSelected: store.setThemeMode,
            itemBuilder: (_) => const [
              PopupMenuItem(value: ThemeMode.light, child: Text('Light')),
              PopupMenuItem(value: ThemeMode.dark, child: Text('Dark')),
              PopupMenuItem(value: ThemeMode.system, child: Text('System')),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: wide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: (i) => setState(() => _index = i),
                  labelType: NavigationRailLabelType.all,
                  destinations: destinations
                      .map((d) => NavigationRailDestination(icon: d.icon, selectedIcon: d.selectedIcon, label: Text(d.label)))
                      .toList(),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: pages[_index]),
              ],
            )
          : pages[_index],
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: destinations,
            ),
    );
  }
}
