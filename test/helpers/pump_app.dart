import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pruno/src/core/app.dart';
import 'package:pruno/src/data/core/repository_provider.dart';
import 'package:pruno/src/data/model/models.dart';
import 'package:pruno/src/data/platform/platform_service.dart';
import 'package:pruno/src/data/relocation/relocation_models.dart';
import 'package:pruno/src/data/settings/settings_store.dart';
import 'package:pruno/src/presentation/home/home_page.dart';

/// Starts the real app on fake data sources.
Future<void> pumpPruno(
  WidgetTester tester, {
  required PlatformService platform,
  required SettingsStore settingsStore,
  List<CleanupRule> rules = const [],
  List<CacheLocationDef>? cacheDefs,
}) async {
  overrideDataSources(
    platformService: platform,
    settingsStore: settingsStore,
    rules: rules,
    cacheDefs: cacheDefs,
  );
  await tester.pumpWidget(const App());
  await settleUntil(tester, () => find.byType(HomePage).evaluate().isNotEmpty);
}

/// The bloc of type [T] that the home page provides.
T blocOf<T extends StateStreamableSource<Object?>>(WidgetTester tester) =>
    BlocProvider.of<T>(tester.element(find.byType(HomePage)));

/// Pumps while real async work (isolates, file IO) runs, until [done]
/// holds or about 5 seconds pass.
Future<void> settleUntil(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 100; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    if (i > 3 && done()) break;
  }
  await tester.pumpAndSettle();
}
