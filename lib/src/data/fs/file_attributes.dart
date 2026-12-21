import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

/// Clears the read-only flag on Windows (Git objects and the Go module cache
/// are read-only, which makes a plain delete fail). Returns true if cleared.
bool clearReadOnly(String path) {
  if (!Platform.isWindows) return false;
  return using(
    (arena) =>
        SetFileAttributes(arena.pcwstr(path), FILE_ATTRIBUTE_NORMAL).value,
  );
}
