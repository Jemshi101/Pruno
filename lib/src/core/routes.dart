import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pruno/src/application/core/bloc_provider.dart';
import 'package:pruno/src/presentation/home/home_page.dart';

/// The home page hosts every feature page, so their blocs live here and
/// keep their state while the user switches pages.
final Map<String, Widget Function(BuildContext context)> routes = {
  HomePage.route: (_) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => provideHomeBloc()),
      BlocProvider(create: (_) => provideDrivesBloc()),
      BlocProvider(create: (_) => provideCleanUpBloc()),
      BlocProvider(create: (_) => provideExploreBloc()),
      BlocProvider(create: (_) => provideRelocateBloc()),
      BlocProvider(create: (_) => provideLinksBloc()),
      BlocProvider(create: (_) => provideActivityBloc()),
      BlocProvider(create: (_) => provideSettingsBloc()),
    ],
    child: const HomePage(),
  ),
};
