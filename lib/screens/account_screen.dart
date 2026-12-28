import 'package:material_ui/material_ui.dart';
import '../core/i18n.dart';
import '../services/firebase_service.dart';
import '../services/fixmap_store.dart';
import '../widgets/shared_widgets.dart';
import 'issue_detail_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key, required this.store});

  final FixMapStore store;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  bool _isSignUp = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _googleSignIn() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await FixMapFirebase.signInWithGoogle();
      if (mounted) setState(() {});
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _emailSubmit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_isSignUp) {
        await FixMapFirebase.createAccount(_emailCtrl.text, _passCtrl.text, _nameCtrl.text);
      } else {
        await FixMapFirebase.signInWithEmail(_emailCtrl.text, _passCtrl.text);
      }
      if (mounted) setState(() {});
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final s = store.s;
    final theme = Theme.of(context);
    final fbUser = FixMapFirebase.currentUser;
    final myIssues = store.issues.where((i) => i.reportedByMe || i.confirmedByMe || i.followedByMe).toList();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // 1. Account / Sign In
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: fbUser != null
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Account', style: theme.textTheme.titleMedium),
                          const SizedBox(height: 6),
                          Text(fbUser.displayName ?? fbUser.email ?? fbUser.uid),
                          if (fbUser.email != null) Text(fbUser.email!, style: theme.textTheme.bodySmall),
                          const SizedBox(height: 10),
                          OutlinedButton(
                            onPressed: () async {
                              await FixMapFirebase.signOut();
                              if (mounted) setState(() {});
                            },
                            child: const Text('Sign out'),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Sign in', style: theme.textTheme.titleMedium),
                          Text('Your contact details stay private.', style: theme.textTheme.bodySmall),
                          const SizedBox(height: 10),
                          if (_error != null) ...[
                            Text(_error!, style: TextStyle(color: theme.colorScheme.error, fontSize: 12.5)),
                            const SizedBox(height: 8),
                          ],
                          OutlinedButton.icon(
                            onPressed: _busy ? null : _googleSignIn,
                            icon: const Icon(Icons.login),
                            label: const Text('Continue with Google'),
                          ),
                          const SizedBox(height: 10),
                          if (_isSignUp) ...[
                            TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Name')),
                            const SizedBox(height: 8),
                          ],
                          TextField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(labelText: 'Email'),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _passCtrl,
                            obscureText: true,
                            decoration: const InputDecoration(labelText: 'Password'),
                          ),
                          const SizedBox(height: 10),
                          FilledButton(
                            onPressed: _busy ? null : _emailSubmit,
                            child: Text(_isSignUp ? 'Create account' : 'Sign in with Email'),
                          ),
                          TextButton(
                            onPressed: () => setState(() => _isSignUp = !_isSignUp),
                            child: Text(_isSignUp ? 'Already have an account? Sign in' : 'New here? Create an account'),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 12),

            // 2. My Reports
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('My reports (${myIssues.length})', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    if (myIssues.isEmpty)
                      Text('Reports you submit, confirm, or follow appear here.', style: theme.textTheme.bodySmall)
                    else
                      ...myIssues.map(
                        (i) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text('${i.publicRef} · ${s.categoryName(i.category)}'),
                          subtitle: Text(i.address),
                          trailing: StatusPill(status: i.status, s: s),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => IssueDetailScreen(store: store, issueId: i.id)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // 3. Appearance & Language
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Appearance & Language', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 10),
                    SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode_outlined, size: 17), label: Text('Light')),
                        ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode_outlined, size: 17), label: Text('Dark')),
                        ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.desktop_windows_outlined, size: 17), label: Text('System')),
                      ],
                      selected: {store.themeMode},
                      onSelectionChanged: (sel) => store.setThemeMode(sel.first),
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<AppLang>(
                      segments: const [
                        ButtonSegment(value: AppLang.en, label: Text('EN')),
                        ButtonSegment(value: AppLang.ru, label: Text('RU')),
                        ButtonSegment(value: AppLang.uz, label: Text('UZ')),
                      ],
                      selected: {store.lang},
                      onSelectionChanged: (sel) => store.setLang(sel.first),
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
