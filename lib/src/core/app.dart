import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:pruno/config.dart';
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/core/headless.dart';
import 'package:pruno/src/core/routes.dart';
import 'package:pruno/src/data/core/repository_provider.dart';
import 'package:pruno/src/presentation/core/theme/themes.dart';
import 'package:pruno/src/presentation/home/home_page.dart';
import 'package:pruno/src/utils/error_logger.dart';
import 'package:pruno/src/utils/guard.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> _init() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Disable DebugPrint in Release Mode
  if (Config.appMode == AppMode.release) {
    debugPrint = (String? message, {int? wrapWidth}) {};
  }

  // Exclusions must be in place before anything can be cleaned or moved.
  await Guard.runAsync(() => provideSettingsRepository().exclusions());
}

Future<void> initApp(List<String> args) async {
  await runZonedGuarded<Future<void>>(
    () async {
      // Started by the OS scheduler: do the job without a window, then quit.
      if (isHeadless(args)) {
        WidgetsFlutterBinding.ensureInitialized();
        await runHeadless(args);
        exit(0);
      }
      await _init();
      runApp(const App());
    },
    (error, stackTrace) {
      ErrorLogger().recordError(exception: error, stackTrace: stackTrace);
    },
  );
}

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      onGenerateTitle: (context) => S.of(context).labelAppName,
      debugShowCheckedModeBanner: Config.appFlavor is! Production && kDebugMode,
      theme: getAppThemeData(Brightness.light),
      darkTheme: getAppThemeData(Brightness.dark),
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      initialRoute: HomePage.route,
      routes: routes,
    );
  }
}
