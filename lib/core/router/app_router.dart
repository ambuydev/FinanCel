import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/planilla/presentation/planilla_screen.dart';
import '../../features/importacion/presentation/upload_screen.dart';
import '../../features/reportes/presentation/reports_screen.dart';
import '../../features/hogar/presentation/settings_screen.dart';
import '../../features/movimientos/presentation/transactions_screen.dart';
import '../../features/cuotas/presentation/installments_screen.dart';
import '../../features/recurrentes/presentation/recurring_screen.dart';
import '../../features/metas/presentation/goals_screen.dart';
import '../../features/cuentas/presentation/accounts_screen.dart';
import '../../features/proyectos/presentation/projects_screen.dart';
import '../../features/mantenimiento/presentation/maintenance_screen.dart';
import '../../features/auth/presentation/auth_screen.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/biometric_lock_screen.dart';
import '../../shell/presentation/main_shell.dart';

class GoRouterRefreshStream extends ChangeNotifier {
  late final StreamSubscription<dynamic> _subscription;

  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final authRepo = ref.watch(authRepositoryProvider);

  return GoRouter(
    initialLocation: '/auth',
    refreshListenable: GoRouterRefreshStream(authRepo.authStateChanges),
    redirect: (context, state) {
      final user = authRepo.currentUser;
      final isAuthRoute = state.matchedLocation == '/auth';

      if (user == null) {
        return isAuthRoute ? null : '/auth';
      }

      if (isAuthRoute) {
        return '/';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/auth',
        name: 'auth',
        builder: (context, state) => const AuthScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => BiometricLockWrapper(
          child: MainShell(child: child),
        ),
        routes: [
          GoRoute(
            path: '/',
            name: 'planilla',
            builder: (context, state) => const PlanillaScreen(),
          ),
          GoRoute(
            path: '/cuentas',
            name: 'cuentas',
            builder: (context, state) => const AccountsScreen(),
          ),
          GoRoute(
            path: '/metas',
            name: 'metas',
            builder: (context, state) => const GoalsScreen(),
          ),
          GoRoute(
            path: '/proyectos',
            name: 'proyectos',
            builder: (context, state) => const ProjectsScreen(),
          ),
          GoRoute(
            path: '/cargar',
            name: 'cargar',
            builder: (context, state) => const UploadScreen(),
          ),
          GoRoute(
            path: '/reportes',
            name: 'reportes',
            builder: (context, state) => const ReportsScreen(),
          ),
          GoRoute(
            path: '/ajustes',
            name: 'ajustes',
            builder: (context, state) => const SettingsScreen(),
          ),
          GoRoute(
            path: '/mantenimiento',
            name: 'mantenimiento',
            builder: (context, state) => const MaintenanceScreen(),
          ),
          GoRoute(
            path: '/movimientos',
            name: 'movimientos',
            builder: (context, state) => const TransactionsScreen(),
          ),
          GoRoute(
            path: '/cuotas',
            name: 'cuotas',
            builder: (context, state) => const InstallmentsScreen(),
          ),
          GoRoute(
            path: '/recurrentes',
            name: 'recurrentes',
            builder: (context, state) => const RecurringScreen(),
          ),
        ],
      ),
    ],
  );
});

// Legacy backward-compatible export
final appRouter = GoRouter(
  initialLocation: '/auth',
  routes: [
    GoRoute(
      path: '/auth',
      name: 'auth',
      builder: (context, state) => const AuthScreen(),
    ),
    ShellRoute(
      builder: (context, state, child) => BiometricLockWrapper(
        child: MainShell(child: child),
      ),
      routes: [
        GoRoute(
          path: '/',
          name: 'planilla',
          builder: (context, state) => const PlanillaScreen(),
        ),
        GoRoute(
          path: '/cuentas',
          name: 'cuentas',
          builder: (context, state) => const AccountsScreen(),
        ),
        GoRoute(
          path: '/metas',
          name: 'metas',
          builder: (context, state) => const GoalsScreen(),
        ),
        GoRoute(
          path: '/proyectos',
          name: 'proyectos',
          builder: (context, state) => const ProjectsScreen(),
        ),
        GoRoute(
          path: '/cargar',
          name: 'cargar',
          builder: (context, state) => const UploadScreen(),
        ),
        GoRoute(
          path: '/reportes',
          name: 'reportes',
          builder: (context, state) => const ReportsScreen(),
        ),
        GoRoute(
          path: '/ajustes',
          name: 'ajustes',
          builder: (context, state) => const SettingsScreen(),
        ),
        GoRoute(
          path: '/mantenimiento',
          name: 'mantenimiento',
          builder: (context, state) => const MaintenanceScreen(),
        ),
        GoRoute(
          path: '/movimientos',
          name: 'movimientos',
          builder: (context, state) => const TransactionsScreen(),
        ),
        GoRoute(
          path: '/cuotas',
          name: 'cuotas',
          builder: (context, state) => const InstallmentsScreen(),
        ),
        GoRoute(
          path: '/recurrentes',
          name: 'recurrentes',
          builder: (context, state) => const RecurringScreen(),
        ),
      ],
    ),
  ],
);
