import 'dart:io';

import 'package:pruno/generated/l10n.dart';

/// Words that differ by operating system.
abstract final class PlatformWords {
  /// "Recycle Bin" on Windows, "Trash" on macOS and Linux.
  static String get bin =>
      Platform.isWindows ? S.current.labelRecycleBin : S.current.labelTrash;
}
