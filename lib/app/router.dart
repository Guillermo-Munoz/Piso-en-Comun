import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/admin/presentation/admin_providers.dart';
import '../features/admin/presentation/admin_screen.dart';
import '../features/agenda/domain/activity.dart';
import '../features/agenda/presentation/activity_form_screen.dart';
import '../features/agenda/presentation/agenda_screen.dart';
import '../features/auth/domain/auth_status.dart';
import '../features/documents/presentation/documents_screen.dart';
import '../features/documents/presentation/upload_document_screen.dart';
import '../features/expenses/presentation/closing_screen.dart';
import '../features/expenses/presentation/expense_detail_screen.dart';
import '../features/expenses/presentation/expense_form_screen.dart';
import '../features/expenses/presentation/expenses_screen.dart';
import '../features/expenses/presentation/generate_month_screen.dart';
import '../features/expenses/presentation/recurring_expenses_screen.dart';
import '../features/expenses/presentation/template_form_screen.dart';
import '../features/auth/presentation/auth_providers.dart';
import '../features/auth/presentation/forgot_password_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/auth/presentation/welcome_screen.dart';
import '../features/flats/presentation/flat_detail_screen.dart';
import '../features/invoices/presentation/invoices_screen.dart';
import '../features/flats/presentation/flat_form_screen.dart';
import '../features/flats/presentation/members_screen.dart';
import '../features/flats/presentation/my_flats_screen.dart';
import '../features/invitations/presentation/invite_screen.dart';
import '../features/invitations/presentation/join_flat_screen.dart';
import '../features/issues/presentation/issue_detail_screen.dart';
import '../features/issues/presentation/issue_form_screen.dart';
import '../features/issues/presentation/issues_screen.dart';
import '../features/profile/presentation/profile_screen.dart';

/// The app administrator's sign-in and dashboard. Not linked from the app;
/// the server, not this path, decides who is an admin.
const adminPath = '/w-l-ha-ce';

const _publicPaths = {
  '/welcome',
  '/login',
  '/register',
  '/forgot-password',
  adminPath,
};

/// Where to send the user for [status] when they try to open [location], or
/// null to let them through. [isAdmin] is null while the role is unknown.
String? authRedirect(AuthStatus status, Uri location, {bool? isAdmin}) {
  final path = location.path;
  switch (status) {
    // The admin account only uses the dashboard.
    // /forgot-password stays reachable: its recovery code signs in first.
    case SignedIn() when isAdmin == true:
      return path == adminPath || path == '/forgot-password' ? null : adminPath;
    case SignedIn():
      // /forgot-password is left alone: verifying the recovery code signs
      // the user in before the new password is saved.
      return const {'/welcome', '/login', '/register'}.contains(path)
          ? '/flats'
          : null;
    case SignedOut(:final reason):
      if (_publicPaths.contains(path)) return null;
      // An expired session goes straight to the login, which explains why.
      return reason == SessionEndReason.expired
          ? '/login?expired=1'
          : '/welcome';
  }
}

/// The new-activity form, prefilled from the optional `title` and
/// `category` query parameters (a breakdown schedules the technician's
/// visit this way). An unknown category is ignored.
ActivityFormScreen newActivityScreen(
  String flatId,
  Map<String, String> query,
) => ActivityFormScreen(
  flatId: flatId,
  initialTitle: query['title'],
  initialCategory: ActivityCategory.values
      .where((category) => category.dbValue == query['category'])
      .firstOrNull,
);

final routerProvider = Provider<GoRouter>((ref) {
  final status = ValueNotifier<AuthStatus>(ref.read(authStatusProvider));
  ref.listen(authStatusProvider, (_, next) => status.value = next);
  final isAdmin = ValueNotifier<bool?>(null);
  ref.listen(
    isAppAdminProvider,
    (_, next) => isAdmin.value = next.value,
    fireImmediately: true,
  );

  final router = GoRouter(
    initialLocation: '/flats',
    refreshListenable: Listenable.merge([status, isAdmin]),
    redirect: (context, state) =>
        authRedirect(status.value, state.uri, isAdmin: isAdmin.value),
    routes: [
      GoRoute(
        path: '/welcome',
        pageBuilder: (context, state) => _page(state, const WelcomeScreen()),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) => _page(
          state,
          LoginScreen(
            sessionExpired: state.uri.queryParameters['expired'] == '1',
          ),
        ),
      ),
      GoRoute(
        path: '/register',
        pageBuilder: (context, state) => _page(state, const RegisterScreen()),
      ),
      GoRoute(
        path: '/forgot-password',
        pageBuilder: (context, state) =>
            _page(state, const ForgotPasswordScreen()),
      ),
      GoRoute(
        path: '/flats',
        pageBuilder: (context, state) => _page(state, const MyFlatsScreen()),
        routes: [
          GoRoute(
            path: 'new',
            pageBuilder: (context, state) =>
                _page(state, const FlatFormScreen()),
          ),
          GoRoute(
            path: ':flatId',
            pageBuilder: (context, state) => _page(
              state,
              FlatDetailScreen(flatId: state.pathParameters['flatId']!),
            ),
            routes: [
              GoRoute(
                path: 'edit',
                pageBuilder: (context, state) => _page(
                  state,
                  FlatFormScreen(flatId: state.pathParameters['flatId']),
                ),
              ),
              GoRoute(
                path: 'agenda',
                pageBuilder: (context, state) => _page(
                  state,
                  AgendaScreen(flatId: state.pathParameters['flatId']!),
                ),
                routes: [
                  GoRoute(
                    path: 'new',
                    pageBuilder: (context, state) => _page(
                      state,
                      newActivityScreen(
                        state.pathParameters['flatId']!,
                        state.uri.queryParameters,
                      ),
                    ),
                  ),
                  GoRoute(
                    path: ':activityId/edit',
                    pageBuilder: (context, state) => _page(
                      state,
                      ActivityFormScreen(
                        flatId: state.pathParameters['flatId']!,
                        activityId: state.pathParameters['activityId'],
                      ),
                    ),
                  ),
                ],
              ),
              GoRoute(
                path: 'expenses',
                pageBuilder: (context, state) => _page(
                  state,
                  ExpensesScreen(flatId: state.pathParameters['flatId']!),
                ),
                routes: [
                  GoRoute(
                    path: 'new',
                    pageBuilder: (context, state) => _page(
                      state,
                      ExpenseFormScreen(
                        flatId: state.pathParameters['flatId']!,
                      ),
                    ),
                  ),
                  // Before ':expenseId', which would otherwise capture it.
                  GoRoute(
                    path: 'recurring',
                    pageBuilder: (context, state) => _page(
                      state,
                      RecurringExpensesScreen(
                        flatId: state.pathParameters['flatId']!,
                      ),
                    ),
                    routes: [
                      GoRoute(
                        path: 'new',
                        pageBuilder: (context, state) => _page(
                          state,
                          TemplateFormScreen(
                            flatId: state.pathParameters['flatId']!,
                          ),
                        ),
                      ),
                      GoRoute(
                        path: 'generate',
                        pageBuilder: (context, state) => _page(
                          state,
                          GenerateMonthScreen(
                            flatId: state.pathParameters['flatId']!,
                          ),
                        ),
                      ),
                      GoRoute(
                        path: ':templateId/edit',
                        pageBuilder: (context, state) => _page(
                          state,
                          TemplateFormScreen(
                            flatId: state.pathParameters['flatId']!,
                            templateId: state.pathParameters['templateId'],
                          ),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: ':expenseId',
                    pageBuilder: (context, state) => _page(
                      state,
                      ExpenseDetailScreen(
                        flatId: state.pathParameters['flatId']!,
                        expenseId: state.pathParameters['expenseId']!,
                      ),
                    ),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        pageBuilder: (context, state) => _page(
                          state,
                          ExpenseFormScreen(
                            flatId: state.pathParameters['flatId']!,
                            expenseId: state.pathParameters['expenseId'],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              GoRoute(
                path: 'documents',
                pageBuilder: (context, state) => _page(
                  state,
                  DocumentsScreen(flatId: state.pathParameters['flatId']!),
                ),
                routes: [
                  GoRoute(
                    path: 'upload',
                    pageBuilder: (context, state) => _page(
                      state,
                      UploadDocumentScreen(
                        flatId: state.pathParameters['flatId']!,
                      ),
                    ),
                  ),
                ],
              ),
              GoRoute(
                path: 'issues',
                pageBuilder: (context, state) => _page(
                  state,
                  IssuesScreen(flatId: state.pathParameters['flatId']!),
                ),
                routes: [
                  GoRoute(
                    path: 'new',
                    pageBuilder: (context, state) => _page(
                      state,
                      IssueFormScreen(flatId: state.pathParameters['flatId']!),
                    ),
                  ),
                  GoRoute(
                    path: ':issueId',
                    pageBuilder: (context, state) => _page(
                      state,
                      IssueDetailScreen(
                        flatId: state.pathParameters['flatId']!,
                        issueId: state.pathParameters['issueId']!,
                      ),
                    ),
                  ),
                ],
              ),
              GoRoute(
                path: 'closing',
                pageBuilder: (context, state) => _page(
                  state,
                  ClosingScreen(flatId: state.pathParameters['flatId']!),
                ),
              ),
              GoRoute(
                path: 'invite',
                pageBuilder: (context, state) => _page(
                  state,
                  InviteScreen(flatId: state.pathParameters['flatId']!),
                ),
              ),
              GoRoute(
                path: 'members',
                pageBuilder: (context, state) => _page(
                  state,
                  MembersScreen(flatId: state.pathParameters['flatId']!),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/join',
        pageBuilder: (context, state) => _page(state, const JoinFlatScreen()),
      ),
      GoRoute(
        path: '/profile',
        pageBuilder: (context, state) => _page(state, const ProfileScreen()),
      ),
      GoRoute(
        path: '/invoices',
        pageBuilder: (context, state) => _page(state, const InvoicesScreen()),
      ),
      GoRoute(
        path: adminPath,
        pageBuilder: (context, state) => _page(state, const AdminScreen()),
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    status.dispose();
    isAdmin.dispose();
  });
  return router;
});

/// Every screen is a MaterialPage, so the theme's page transitions run and
/// Hero widgets (the flat's cover photo) fly between screens. Left to itself,
/// go_router does not detect this MaterialApp and builds pages with no
/// transition at all.
Page<void> _page(GoRouterState state, Widget child) =>
    MaterialPage<void>(key: state.pageKey, child: child);
