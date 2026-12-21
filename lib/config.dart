import 'package:flutter/foundation.dart';

enum AppMode { debug, profile, release }

abstract class Flavor {
  String get name;
}

class Development extends Flavor {
  @override
  String get name => "DEVELOPMENT";
}

class Production extends Flavor {
  @override
  String get name => "PRODUCTION";
}

class Config {
  Config._();

  static Flavor appFlavor = Development();

  static AppMode get appMode => kReleaseMode
      ? AppMode.release
      : kProfileMode
      ? AppMode.profile
      : AppMode.debug;
}
