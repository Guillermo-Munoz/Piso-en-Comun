import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/errors/error_view.dart';
import '../../../core/widgets/glow.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/password_field.dart';
import '../../../core/widgets/submit_button.dart';
import '../../../l10n/l10n.dart';
import '../../auth/domain/auth_failure.dart';
import '../../auth/domain/auth_status.dart';
import '../../auth/presentation/auth_messages.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../auth/presentation/validators.dart';
import 'admin_activity_view.dart';
import 'admin_flats_view.dart';
import 'admin_invoices_view.dart';
import 'admin_overview_view.dart';
import 'admin_providers.dart';
import 'admin_users_view.dart';

/// The app administrator's own entrance: a sign-in without a session, the
/// dashboard for the admin, and a refusal for any other account. The server
/// checks the role on every call; this screen only picks what to show.
///
/// The whole area wears the orange palette, whatever palette the user picked
/// for the app, so the admin always knows where they are. Screens are
/// transparent over the app's backdrop, so it paints its own orange one.
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: buildTheme(Theme.of(context).brightness, AppPalette.ember),
      child: const GlowBackdrop(child: _AdminGate()),
    );
  }
}

class _AdminGate extends ConsumerWidget {
  const _AdminGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(authStatusProvider) is SignedOut) return const _AdminLogin();
    final isAdmin = ref.watch(isAppAdminProvider);
    return switch (isAdmin) {
      AsyncData(value: true) => const AdminDashboard(),
      AsyncData() => const _NotAdmin(),
      AsyncError(:final error) => Scaffold(
        body: ErrorView(
          error: error,
          onRetry: () => ref.invalidate(isAppAdminProvider),
        ),
      ),
      _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
    };
  }
}

class _AdminLogin extends ConsumerStatefulWidget {
  const _AdminLogin();

  @override
  ConsumerState<_AdminLogin> createState() => _AdminLoginState();
}

class _AdminLoginState extends ConsumerState<_AdminLogin> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .signIn(email: _email.text, password: _password.text);
    } on AuthFailureException catch (e) {
      if (mounted) setState(() => _error = authFailureMessage(e.failure));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return AutofillGroup(
      child: Form(
        key: _formKey,
        child: FormPage(
          title: l10n.adminSignInTitle,
          showTitle: false,
          children: [
            Icon(
              Icons.admin_panel_settings_outlined,
              size: 48,
              color: theme.colorScheme.primary,
            ),
            Text(
              l10n.adminSignInTitle,
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            Text(
              'Piso en Común',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            TextFormField(
              key: const Key('admin-email'),
              controller: _email,
              decoration: InputDecoration(labelText: l10n.authEmailLabel),
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              validator: validateEmail,
            ),
            PasswordField(
              key: const Key('admin-password'),
              controller: _password,
              labelText: l10n.authPasswordLabel,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              validator: validatePasswordPresent,
            ),
            if (_error != null) FormErrorText(_error!),
            SubmitButton(
              label: l10n.authSignIn,
              submitting: _submitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _NotAdmin extends ConsumerWidget {
  const _NotAdmin();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              Text(context.l10n.adminNotAdmin, textAlign: TextAlign.center),
              OutlinedButton.icon(
                onPressed: () => ref.read(authControllerProvider).signOut(),
                icon: const Icon(Icons.logout),
                label: Text(context.l10n.profileSignOut),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _Section {
  overview(Icons.space_dashboard_outlined, Icons.space_dashboard),
  users(Icons.people_outline, Icons.people),
  flats(Icons.home_outlined, Icons.home),
  invoices(Icons.receipt_long_outlined, Icons.receipt_long),
  activity(Icons.history, Icons.history);

  const _Section(this.icon, this.selectedIcon);

  final IconData icon;
  final IconData selectedIcon;

  String label(AppLocalizations l10n) => switch (this) {
    overview => l10n.adminSectionOverview,
    users => l10n.adminSectionUsers,
    flats => l10n.adminSectionFlats,
    invoices => l10n.adminSectionInvoices,
    activity => l10n.adminSectionActivity,
  };
}

/// Sidebar on wide windows, bottom bar on phones, one section at a time.
class AdminDashboard extends ConsumerStatefulWidget {
  const AdminDashboard({super.key});

  @override
  ConsumerState<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends ConsumerState<AdminDashboard> {
  _Section _section = _Section.overview;

  void _reload() => ref
    ..invalidate(adminStatsProvider)
    ..invalidate(adminUsersProvider)
    ..invalidate(adminFlatsProvider)
    ..invalidate(adminInvoicesProvider)
    ..invalidate(adminAuditLogProvider);

  void _signOut() => ref.read(authControllerProvider).signOut();

  Widget _body() => switch (_section) {
    _Section.overview => AdminOverviewView(
      onOpenActivity: () => setState(() => _section = _Section.activity),
    ),
    _Section.users => const AdminUsersView(),
    _Section.flats => const AdminFlatsView(),
    _Section.invoices => const AdminInvoicesView(),
    _Section.activity => const AdminActivityView(),
  };

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final actions = [
      IconButton(
        tooltip: l10n.adminRefresh,
        onPressed: _reload,
        icon: const Icon(Icons.refresh),
      ),
      IconButton(
        tooltip: l10n.profileSignOut,
        onPressed: _signOut,
        icon: const Icon(Icons.logout),
      ),
    ];

    if (width < 840) {
      return Scaffold(
        appBar: AppBar(title: Text(_section.label(l10n)), actions: actions),
        body: _body(),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _section.index,
          onDestinationSelected: (i) =>
              setState(() => _section = _Section.values[i]),
          destinations: [
            for (final s in _Section.values)
              NavigationDestination(
                icon: Icon(s.icon),
                selectedIcon: Icon(s.selectedIcon),
                label: s.label(l10n),
              ),
          ],
        ),
      );
    }

    final extended = width >= 1200;
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            NavigationRail(
              extended: extended,
              minExtendedWidth: 220,
              selectedIndex: _section.index,
              onDestinationSelected: (i) =>
                  setState(() => _section = _Section.values[i]),
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: extended
                    ? SizedBox(
                        width: 188,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Piso en Común',
                              style: theme.textTheme.titleMedium,
                            ),
                            Text(
                              l10n.adminSubtitle,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      )
                    : Icon(
                        Icons.admin_panel_settings_outlined,
                        color: theme.colorScheme.primary,
                      ),
              ),
              trailing: Expanded(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: actions,
                    ),
                  ),
                ),
              ),
              destinations: [
                for (final s in _Section.values)
                  NavigationRailDestination(
                    icon: Icon(s.icon),
                    selectedIcon: Icon(s.selectedIcon),
                    label: Text(s.label(l10n)),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: _body()),
          ],
        ),
      ),
    );
  }
}
