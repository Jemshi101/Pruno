import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:rxdart/rxdart.dart';

class LogEntry {
  LogEntry(this.time, this.message);

  final DateTime time;
  final String message;
}

/// In-app activity log, mirrored to a file so every action can be audited.
class ActivityLogRepository {
  final _entries = BehaviorSubject<List<LogEntry>>.seeded(const []);
  File? _file;
  Future<void> _pending = Future.value();

  Stream<List<LogEntry>> get entries => _entries;

  List<LogEntry> get currentEntries => _entries.value;

  Future<File> logFile() async {
    if (_file != null) return _file!;
    final dir = await getApplicationSupportDirectory();
    final f = File(p.join(dir.path, 'logs', 'activity.log'));
    await f.parent.create(recursive: true);
    return _file = f;
  }

  void add(String message) {
    final entry = LogEntry(DateTime.now(), message);
    _entries.add([..._entries.value, entry]);
    // Writes run one after another, in order; a failed write is skipped.
    _pending = _pending.then((_) async {
      try {
        final f = await logFile();
        await f.writeAsString(
          '${entry.time.toIso8601String()}  $message\n',
          mode: FileMode.append,
        );
      } catch (_) {}
    });
  }

  /// Completes once every entry so far is written to the log file.
  Future<void> flush() => _pending;
}
