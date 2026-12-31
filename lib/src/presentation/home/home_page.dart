import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/bloc/activity/activity_bloc.dart';
import 'package:pruno/src/application/bloc/activity/activity_event.dart';
import 'package:pruno/src/application/bloc/clean_up/clean_up_bloc.dart';
import 'package:pruno/src/application/bloc/clean_up/clean_up_state.dart';
import 'package:pruno/src/application/bloc/drives/drives_bloc.dart';
import 'package:pruno/src/application/bloc/drives/drives_event.dart';
import 'package:pruno/src/application/bloc/explore/explore_bloc.dart';
import 'package:pruno/src/application/bloc/explore/explore_event.dart';
import 'package:pruno/src/application/bloc/home/home_bloc.dart';
import 'package:pruno/src/application/bloc/home/home_event.dart';
import 'package:pruno/src/application/bloc/home/home_state.dart';
import 'package:pruno/src/application/bloc/links/links_bloc.dart';
import 'package:pruno/src/application/bloc/links/links_event.dart';
import 'package:pruno/src/application/bloc/relocate/relocate_bloc.dart';
import 'package:pruno/src/application/bloc/relocate/relocate_event.dart';
import 'package:pruno/src/application/bloc/relocate/relocate_state.dart';
import 'package:pruno/src/application/bloc/settings/settings_bloc.dart';
import 'package:pruno/src/application/bloc/settings/settings_event.dart';
import 'package:pruno/src/application/core/base_bloc.dart';
import 'package:pruno/src/core/app_constants.dart';
import 'package:pruno/src/presentation/activity/activity_page.dart';
import 'package:pruno/src/presentation/clean_up/clean_up_page.dart';
import 'package:pruno/src/presentation/core/base_state.dart';
import 'package:pruno/src/presentation/core/theme/colors.dart';
import 'package:pruno/src/presentation/core/theme/text_styles.dart';
import 'package:pruno/src/presentation/drives/drives_page.dart';
import 'package:pruno/src/presentation/explore/explore_page.dart';
import 'package:pruno/src/presentation/links/links_page.dart';
import 'package:pruno/src/presentation/relocate/relocate_page.dart';
import 'package:pruno/src/presentation/settings/settings_page.dart';

class HomePage extends StatefulWidget {
  static const String route = '/';

  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomeState();
}

class _HomeState extends BaseState<HomePage> {
  HomeBloc? _bloc;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_bloc != null) return;
    _bloc = BlocProvider.of<HomeBloc>(context);
    final drivesBloc = context.read<DrivesBloc>()..add(LoadDrives());
    final cleanUpBloc = context.read<CleanUpBloc>();
    final exploreBloc = context.read<ExploreBloc>()..add(InitExplore());
    final relocateBloc = context.read<RelocateBloc>()..add(LoadRelocation());
    final linksBloc = context.read<LinksBloc>()..add(LoadLinks());
    final activityBloc = context.read<ActivityBloc>()..add(LoadActivity());
    final settingsBloc = context.read<SettingsBloc>()..add(LoadSettings());

    // Every page's messages show here, so none is lost while another page
    // is open (a move started in Explore reports through the relocate bloc).
    for (final bloc in <BaseBloc>[
      _bloc!,
      drivesBloc,
      cleanUpBloc,
      exploreBloc,
      relocateBloc,
      linksBloc,
      activityBloc,
      settingsBloc,
    ]) {
      listenToMessages(bloc);
    }
    addSubscription(
      cleanUpBloc.eventStream.listen((event) {
        if (event is ScanCompleted) _bloc!.add(NavigateTo(HomeTab.cleanUp));
      }),
    );
    addSubscription(
      linksBloc.eventStream.listen((event) {
        if (event is LinkCreated && event.record.replaced) {
          exploreBloc.add(PathsGone({event.record.link}));
        }
      }),
    );
    addSubscription(
      relocateBloc.eventStream.listen((event) {
        if (event is ProgramsRunning) _onProgramsRunning(event);
      }),
    );
  }

  /// Asks to close the programs, then retries the move as the user chose.
  Future<void> _onProgramsRunning(ProgramsRunning event) async {
    final s = S.of(context);
    final again = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.warning_amber),
        title: Text(s.titleClosePrograms),
        content: Text(s.messageClosePrograms(event.programs.join('\n'))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.btnCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.btnContinueAnyway),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.btnTryAgain),
          ),
        ],
      ),
    );
    if (again == null || !mounted) return;
    context.read<RelocateBloc>().add(
      again ? event.retry.withForce() : event.retry,
    );
  }

  @override
  Widget build(BuildContext context) {
    final page = _getHome(context);
    if (defaultTargetPlatform != TargetPlatform.macOS) return page;
    return _getMacMenuBar(context, page);
  }

  /// The macOS menu bar: About, Settings (Cmd+,), Hide and Quit, plus a
  /// Go menu with Cmd+1… for the pages.
  Widget _getMacMenuBar(BuildContext context, Widget child) {
    final s = S.of(context);
    final home = context.read<HomeBloc>();
    return PlatformMenuBar(
      menus: [
        PlatformMenu(
          label: s.menuApp,
          menus: [
            const PlatformMenuItemGroup(
              members: [
                PlatformProvidedMenuItem(
                  type: PlatformProvidedMenuItemType.about,
                ),
              ],
            ),
            PlatformMenuItemGroup(
              members: [
                PlatformMenuItem(
                  label: s.labelNavSettings,
                  shortcut: const SingleActivator(
                    LogicalKeyboardKey.comma,
                    meta: true,
                  ),
                  onSelected: () => home.add(NavigateTo(HomeTab.settings)),
                ),
              ],
            ),
            const PlatformMenuItemGroup(
              members: [
                PlatformProvidedMenuItem(
                  type: PlatformProvidedMenuItemType.hide,
                ),
                PlatformProvidedMenuItem(
                  type: PlatformProvidedMenuItemType.hideOtherApplications,
                ),
              ],
            ),
            const PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.quit,
            ),
          ],
        ),
        PlatformMenu(
          label: s.menuGo,
          menus: [
            for (final (i, tab) in HomeTab.values.indexed)
              if (i < 9)
                PlatformMenuItem(
                  label: _tabLabel(s, tab),
                  shortcut: SingleActivator(
                    LogicalKeyboardKey(LogicalKeyboardKey.digit1.keyId + i),
                    meta: true,
                  ),
                  onSelected: () => home.add(NavigateTo(tab)),
                ),
          ],
        ),
        PlatformMenu(
          label: s.menuWindow,
          menus: const [
            PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.minimizeWindow,
            ),
            PlatformProvidedMenuItem(
              type: PlatformProvidedMenuItemType.zoomWindow,
            ),
          ],
        ),
      ],
      child: child,
    );
  }

  static String _tabLabel(S s, HomeTab tab) => switch (tab) {
    HomeTab.drives => s.labelNavDrives,
    HomeTab.cleanUp => s.labelNavCleanUp,
    HomeTab.explore => s.labelNavExplore,
    HomeTab.relocate => s.labelNavRelocate,
    HomeTab.links => s.labelNavLinks,
    HomeTab.activity => s.labelNavActivity,
    HomeTab.settings => s.labelNavSettings,
  };

  Widget _getHome(BuildContext context) {
    return BlocBuilder<HomeBloc, HomeState>(
      builder: (context, state) {
        return Scaffold(
          body: Stack(
            children: [
              Row(
                children: [
                  _getNavigationRail(context, state),
                  const VerticalDivider(width: 1),
                  Expanded(child: _getPage(context, state.tab)),
                ],
              ),
              _getRelocationOverlay(context),
            ],
          ),
        );
      },
    );
  }

  Widget _getNavigationRail(BuildContext context, HomeState state) {
    final s = S.of(context);
    return BlocBuilder<CleanUpBloc, CleanUpState>(
      buildWhen: (a, b) => a.results.length != b.results.length,
      builder: (context, cleanUp) {
        return NavigationRail(
          selectedIndex: state.tab.index,
          onDestinationSelected: (i) =>
              _bloc!.add(NavigateTo(HomeTab.values[i])),
          labelType: NavigationRailLabelType.all,
          leading: _getLogo(context),
          destinations: [
            _getDestination(
              Icons.storage_outlined,
              Icons.storage,
              s.labelNavDrives,
            ),
            NavigationRailDestination(
              icon: Badge(
                isLabelVisible: cleanUp.results.isNotEmpty,
                label: Text('${cleanUp.results.length}'),
                child: const Icon(Icons.cleaning_services_outlined),
              ),
              selectedIcon: const Icon(Icons.cleaning_services),
              label: Text(s.labelNavCleanUp),
            ),
            _getDestination(
              Icons.space_dashboard_outlined,
              Icons.space_dashboard,
              s.labelNavExplore,
            ),
            _getDestination(
              Icons.drive_file_move_outline,
              Icons.drive_file_move,
              s.labelNavRelocate,
            ),
            _getDestination(Icons.link, Icons.link, s.labelNavLinks),
            _getDestination(
              Icons.receipt_long_outlined,
              Icons.receipt_long,
              s.labelNavActivity,
            ),
            _getDestination(
              Icons.settings_outlined,
              Icons.settings,
              s.labelNavSettings,
            ),
          ],
        );
      },
    );
  }

  Widget _getLogo(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Units.kStandardPadding),
      child: Image.asset(
        AppIcons.kAppLogo,
        width: Units.kAppLogoSize,
        height: Units.kAppLogoSize,
      ),
    );
  }

  NavigationRailDestination _getDestination(
    IconData icon,
    IconData selectedIcon,
    String label,
  ) {
    return NavigationRailDestination(
      icon: Icon(icon),
      selectedIcon: Icon(selectedIcon),
      label: Text(label),
    );
  }

  Widget _getPage(BuildContext context, HomeTab tab) {
    return switch (tab) {
      HomeTab.drives => const DrivesPage(),
      HomeTab.cleanUp => const CleanUpPage(),
      HomeTab.explore => const ExplorePage(),
      HomeTab.relocate => const RelocatePage(),
      HomeTab.links => const LinksPage(),
      HomeTab.activity => const ActivityPage(),
      HomeTab.settings => const SettingsPage(),
    };
  }

  /// Covers the app while a move runs, showing the current step.
  Widget _getRelocationOverlay(BuildContext context) {
    return BlocBuilder<RelocateBloc, RelocateState>(
      buildWhen: (a, b) => a.jobTitle != b.jobTitle || a.jobStep != b.jobStep,
      builder: (context, state) {
        if (!state.jobRunning) return const SizedBox.shrink();
        return Positioned.fill(
          child: ColoredBox(
            color: AppColors.overlay,
            child: Center(child: _getJobCard(context, state)),
          ),
        );
      },
    );
  }

  Widget _getJobCard(BuildContext context, RelocateState state) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Units.kXLPadding),
        child: SizedBox(
          width: Units.kOverlayWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                state.jobTitle!,
                style: TextStyles.titleMedium(context),
                textAlign: TextAlign.center,
              ),
              const Padding(
                padding: EdgeInsets.only(top: Units.kStandardPadding),
                child: LinearProgressIndicator(),
              ),
              Padding(
                padding: const EdgeInsets.only(top: Units.kMPadding),
                child: Text(state.jobStep, textAlign: TextAlign.center),
              ),
              Padding(
                padding: const EdgeInsets.only(top: Units.kSPadding),
                child: Text(
                  S.of(context).messageKeepOpen,
                  style: TextStyles.bodySmall(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
