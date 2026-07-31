import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../presentation/screens/auth/login_screen.dart';
import '../../presentation/screens/auth/register_screen.dart';
import '../../presentation/screens/auth/forgot_password_screen.dart';
import '../../presentation/screens/home/home_screen.dart';
import '../../presentation/screens/medications/medications_screen.dart';
import '../../presentation/screens/medications/add_medication_screen.dart';
import '../../presentation/screens/routine/routine_screen.dart';
import '../../presentation/screens/health/health_screen.dart';
import '../../presentation/screens/health/vaccines_screen.dart';
import '../../presentation/screens/health/appointments_screen.dart';
import '../../presentation/screens/ai/ai_screen.dart';
import '../../presentation/screens/emergency/emergency_screen.dart';
import '../../presentation/screens/family/family_dashboard_screen.dart';
import '../../presentation/screens/profile/profile_screen.dart';

// Rotas nomeadas
abstract class AppRoutes {
  static const login        = '/login';
  static const register     = '/register';
  static const forgotPass   = '/forgot-password';
  static const home         = '/';
  static const medications  = '/medications';
  static const addMedication= '/medications/add';
  static const routine      = '/routine';
  static const health       = '/health';
  static const vaccines     = '/health/vaccines';
  static const appointments = '/health/appointments';
  static const ai           = '/ai';
  static const emergency    = '/emergency';
  static const family       = '/family';
  static const profile      = '/profile';
}

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.home,
    debugLogDiagnostics: false,

    // Redireciona baseado na sessão do Supabase
    redirect: (context, state) {
      final session = Supabase.instance.client.auth.currentSession;
      final isAuth = session != null;
      final isAuthRoute = state.matchedLocation == AppRoutes.login ||
          state.matchedLocation == AppRoutes.register ||
          state.matchedLocation == AppRoutes.forgotPass;

      if (!isAuth && !isAuthRoute) return AppRoutes.login;
      if (isAuth && isAuthRoute) return AppRoutes.home;
      return null;
    },

    routes: [
      // ── Auth ───────────────────────────────────────────────
      GoRoute(path: AppRoutes.login,      builder: (_, __) => const LoginScreen()),
      GoRoute(path: AppRoutes.register,   builder: (_, __) => const RegisterScreen()),
      GoRoute(path: AppRoutes.forgotPass, builder: (_, __) => const ForgotPasswordScreen()),

      // ── Principal com Shell (BottomNavigationBar) ──────────
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => _AppShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: AppRoutes.home, builder: (_, __) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.medications,
              builder: (_, __) => const MedicationsScreen(),
              routes: [
                GoRoute(path: 'add', builder: (_, __) => const AddMedicationScreen()),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: AppRoutes.routine, builder: (_, __) => const RoutineScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.health,
              builder: (_, __) => const HealthScreen(),
              routes: [
                GoRoute(path: 'vaccines',     builder: (_, __) => const VaccinesScreen()),
                GoRoute(path: 'appointments', builder: (_, __) => const AppointmentsScreen()),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: AppRoutes.family, builder: (_, __) => const FamilyDashboardScreen()),
          ]),
        ],
      ),

      // ── Rotas fora do shell ────────────────────────────────
      GoRoute(path: AppRoutes.ai,        builder: (_, __) => const AiScreen()),
      GoRoute(path: AppRoutes.emergency, builder: (_, __) => const EmergencyScreen()),
      GoRoute(path: AppRoutes.profile,   builder: (_, __) => const ProfileScreen()),
    ],

    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text('Página não encontrada', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => context.go(AppRoutes.home),
              child: const Text('Voltar ao início'),
            ),
          ],
        ),
      ),
    ),
  );
});

// Shell com BottomNavigationBar
class _AppShell extends StatelessWidget {
  final StatefulNavigationShell shell;
  const _AppShell({required this.shell});

  static const _tabs = [
    BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Início'),
    BottomNavigationBarItem(icon: Icon(Icons.medication_outlined), activeIcon: Icon(Icons.medication), label: 'Remédios'),
    BottomNavigationBarItem(icon: Icon(Icons.checklist_outlined), activeIcon: Icon(Icons.checklist), label: 'Rotina'),
    BottomNavigationBarItem(icon: Icon(Icons.favorite_outline), activeIcon: Icon(Icons.favorite), label: 'Saúde'),
    BottomNavigationBarItem(icon: Icon(Icons.people_outline), activeIcon: Icon(Icons.people), label: 'Família'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: shell.currentIndex,
        onTap: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        items: _tabs,
      ),
    );
  }
}
