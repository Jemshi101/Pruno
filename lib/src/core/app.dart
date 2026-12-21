import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pruno/src/application/legacy/providers.dart';
import 'package:pruno/src/presentation/activity/activity_page.dart';
import 'package:pruno/src/presentation/clean_up/clean_up_page.dart';
import 'package:pruno/src/presentation/drives/drives_page.dart';
import 'package:pruno/src/presentation/explore/explore_page.dart';
import 'package:pruno/src/presentation/relocate/relocate_page.dart';
import 'package:pruno/src/presentation/settings/settings_page.dart';

class PrunoApp extends StatelessWidget {
  const PrunoApp({super.key});

  ThemeData _theme(Brightness brightness) => ThemeData(
    colorSchemeSeed: const Color(0xFF0F766E),
    brightness: brightness,
    useMaterial3: true,
    visualDensity: VisualDensity.standard,
  );

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Pruno',
    debugShowCheckedModeBanner: false,
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    home: const _Shell(),
  );
}

class _Shell extends ConsumerWidget {
  const _Shell();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(navIndexProvider);
    final scan = ref.watch(scanControllerProvider);
    return Scaffold(
      body: Stack(
        children: [
          Row(
            children: [
              NavigationRail(
                selectedIndex: index,
                onDestinationSelected: ref.read(navIndexProvider.notifier).go,
                labelType: NavigationRailLabelType.all,
                leading: _getLogo(context),
                destinations: [
                  const NavigationRailDestination(
                    icon: Icon(Icons.storage_outlined),
                    selectedIcon: Icon(Icons.storage),
                    label: Text('Drives'),
                  ),
                  NavigationRailDestination(
                    icon: Badge(
                      isLabelVisible: scan.results.isNotEmpty,
                      label: Text('${scan.results.length}'),
                      child: const Icon(Icons.cleaning_services_outlined),
                    ),
                    selectedIcon: const Icon(Icons.cleaning_services),
                    label: const Text('Clean up'),
                  ),
                  const NavigationRailDestination(
                    icon: Icon(Icons.space_dashboard_outlined),
                    selectedIcon: Icon(Icons.space_dashboard),
                    label: Text('Explore'),
                  ),
                  const NavigationRailDestination(
                    icon: Icon(Icons.drive_file_move_outline),
                    selectedIcon: Icon(Icons.drive_file_move),
                    label: Text('Relocate'),
                  ),
                  const NavigationRailDestination(
                    icon: Icon(Icons.receipt_long_outlined),
                    selectedIcon: Icon(Icons.receipt_long),
                    label: Text('Activity'),
                  ),
                  const NavigationRailDestination(
                    icon: Icon(Icons.settings_outlined),
                    selectedIcon: Icon(Icons.settings),
                    label: Text('Settings'),
                  ),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: switch (index) {
                  0 => const DashboardScreen(),
                  1 => const ResultsScreen(),
                  2 => const ExploreScreen(),
                  3 => const RelocateScreen(),
                  4 => const ActivityScreen(),
                  _ => const SettingsScreen(),
                },
              ),
            ],
          ),
          const RelocationOverlay(),
        ],
      ),
    );
  }

  Widget _getLogo(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Image.asset('assets/icon/pruno.png', width: 40, height: 40),
  );
}
