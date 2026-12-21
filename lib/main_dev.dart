import 'dart:async';

import 'package:pruno/config.dart';
import 'package:pruno/src/core/app.dart';

Future<void> main(List<String> args) async {
  Config.appFlavor = Development();
  await initApp(args);
}
