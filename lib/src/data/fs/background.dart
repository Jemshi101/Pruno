/// Runs long filesystem jobs in isolates with progress updates.
///
/// Each isolate closure is created in its own small function so it captures
/// only plain data (a path and a SendPort), never UI or Riverpod objects,
/// which cannot be sent to another isolate.
library;

import 'dart:isolate';

import 'package:pruno/src/data/fs/duplicates.dart';
import 'package:pruno/src/data/fs/space_analyzer.dart';

Future<T> _withProgress<T>(
  Future<T> Function(SendPort port) start,
  void Function(ScanProgress) onProgress,
) async {
  final port = ReceivePort();
  port.listen((m) {
    if (m is ScanProgress) onProgress(m);
  });
  try {
    return await start(port.sendPort);
  } finally {
    port.close();
  }
}

Future<SpaceReport> _analyze(String root, SendPort port) =>
    Isolate.run(() => analyzeSpace(root, progress: port));

Future<List<DuplicateGroup>> _duplicates(
  List<String> roots,
  Set<String> excludes,
  bool caseInsensitive,
  int minSize,
  SendPort port,
) =>
    Isolate.run(() => findDuplicates(
          roots: roots,
          excludeNames: excludes,
          caseInsensitive: caseInsensitive,
          minSize: minSize,
          progress: port,
        ));

Future<SpaceReport> analyzeSpaceInBackground(String root, void Function(ScanProgress) onProgress) =>
    _withProgress((port) => _analyze(root, port), onProgress);

Future<List<DuplicateGroup>> findDuplicatesInBackground({
  required List<String> roots,
  required Set<String> excludes,
  required bool caseInsensitive,
  int minSize = 1024 * 1024,
  required void Function(ScanProgress) onProgress,
}) =>
    _withProgress((port) => _duplicates(roots, excludes, caseInsensitive, minSize, port), onProgress);
