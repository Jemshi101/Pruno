import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pruno/src/data/activity/activity_kind.dart';
import 'package:rxdart/rxdart.dart';

export 'package:pruno/src/data/activity/activity_kind.dart';

class LogEntry {
  LogEntry(this.time, this.message);

  final DateTime time;
  final String message;

  /// What the entry is about, and the path it names.
  late final ActivityFacts facts = activityFacts(message);
}

/// Parses one log file line: an ISO time, two spaces, then the message.
LogEntry? parseLogLine(String line) {
  final i = line.indexOf('  ');
  if (i <= 0) return null;
  final time = DateTime.tryParse(line.substring(0, i));
  if (time == null) return null;
  return LogEntry(time, line.substring(i + 2));
}

/// In-app activity log, mirrored to a file so every action can be audited.
class ActivityLogRepository {
  final _entries = BehaviorSubject<List<LogEntry>>.seeded(const []);
  final _started = DateTime.now();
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

  /// Entries from earlier sessions, oldest first: the last [max] lines of
  /// the log file written before this session started.
  Future<List<LogEntry>> earlier({int max = 5000}) async {
    try {
      final f = await logFile();
      if (!await f.exists()) return const [];
      final lines = await f.readAsLines();
      final from = lines.length > max ? lines.length - max : 0;
      return [
        for (final line in lines.skip(from))
          if (parseLogLine(line) case final e? when e.time.isBefore(_started))
            e,
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Completes once every entry so far is written to the log file.
  Future<void> flush() => _pending;
}
