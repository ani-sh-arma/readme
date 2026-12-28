import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:readme/core/models/book_models.dart';
import 'package:readme/data/repositories/vault_repository.dart';
import 'package:readme/features/insights/view/insights_screen.dart';
import 'package:readme/features/library/view/book_detail_screen.dart';
import 'package:readme/features/library/view/library_screen.dart';
import 'package:readme/features/onboarding/view/onboarding_screen.dart';
import 'package:readme/features/reader/view/reader_screen.dart';
import 'package:readme/features/settings/view/settings_screen.dart';
import 'package:readme/features/vault_browser/view/vault_browser_screen.dart';

/// Listenable bridge notifying [GoRouter] when the active vault changes.
class VaultRouterRefreshListenable extends ChangeNotifier {
  VaultRouterRefreshListenable(VaultRepository vaultRepo) {
    _sub = vaultRepo.watchActiveVault().listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

/// Builds the application [GoRouter] with stateful 4-tab navigation and
/// full-screen routes for onboarding, book details, and the unified reader.
GoRouter createAppRouter({
  required VaultRepository vaultRepo,
  required VaultRouterRefreshListenable refreshListenable,
}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: vaultRepo.hasActiveVault ? '/' : '/onboarding',
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final hasVault = vaultRepo.hasActiveVault;
      final onOnboarding = state.matchedLocation == '/onboarding';
      if (!hasVault && !onOnboarding) {
        return '/onboarding';
      }
      if (hasVault && onOnboarding) {
        return '/';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const LibraryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/vault',
                builder: (context, state) => const VaultBrowserScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/insights',
                builder: (context, state) => const InsightsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/book/:bookId',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final bookId = state.pathParameters['bookId'] ?? '';
          return BookDetailScreen(bookId: bookId);
        },
      ),
      GoRoute(
        path: '/reader/:bookId',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final bookId = state.pathParameters['bookId'] ?? '';
          final initialLocation = state.extra is BookLocation
              ? state.extra as BookLocation
              : null;
          return ReaderScreen(
            bookId: bookId,
            initialLocation: initialLocation,
          );
        },
      ),
    ],
  );
}

/// Responsive navigation shell preserving tab state via [StatefulNavigationShell].
///
/// Renders a bottom [NavigationBar] on compact screens (`< 600dp`) and a
/// [NavigationRail] on tablets/landscape/desktop (`>= 600dp`).
class AppShellScaffold extends StatelessWidget {
  const AppShellScaffold({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  static const _destinations = <({
    IconData icon,
    IconData selectedIcon,
    String label,
  })>[
    (
      icon: Icons.auto_stories_outlined,
      selectedIcon: Icons.auto_stories,
      label: 'Library',
    ),
    (
      icon: Icons.folder_outlined,
      selectedIcon: Icons.folder,
      label: 'Vault',
    ),
    (
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights,
      label: 'Insights',
    ),
    (
      icon: Icons.tune_outlined,
      selectedIcon: Icons.tune,
      label: 'Settings',
    ),
  ];

  void _onSelect(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= 600;

    if (useRail) {
      final extended = width >= 960;
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: _onSelect,
              extended: extended,
              labelType: extended
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Icon(
                  Icons.menu_book_rounded,
                  size: 28,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              destinations: [
                for (final d in _destinations)
                  NavigationRailDestination(
                    icon: Icon(d.icon),
                    selectedIcon: Icon(d.selectedIcon),
                    label: Text(d.label),
                  ),
              ],
            ),
            const VerticalDivider(width: 1, thickness: 1),
            Expanded(child: navigationShell),
          ],
        ),
      );
    }

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: _onSelect,
        destinations: [
          for (final d in _destinations)
            NavigationDestination(
              icon: Icon(d.icon),
              selectedIcon: Icon(d.selectedIcon),
              label: d.label,
            ),
        ],
      ),
    );
  }
}
