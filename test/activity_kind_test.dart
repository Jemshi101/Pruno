import 'package:flutter_test/flutter_test.dart';
import 'package:pruno/src/data/activity/activity_log_repository.dart';

void main() {
  test('messages are sorted into kinds, with the path they name', () {
    final cases = <String, (ActivityKind, String?)>{
      'Moved to Recycle Bin: /home/me/a b.zip': (
        ActivityKind.removed,
        '/home/me/a b.zip',
      ),
      r'Deleted C:\Users\me\.gradle\caches\x (Gradle caches): 4.0 MB freed': (
        ActivityKind.removed,
        r'C:\Users\me\.gradle\caches\x',
      ),
      'Could not move /a/b: in use': (ActivityKind.errors, '/a/b'),
      'Linked /work/app/sdk -> /shared/sdk (directory link)': (
        ActivityKind.links,
        '/work/app/sdk',
      ),
      'Moved folder /home/me/Old → /mnt/data/Pruno/Old (link left behind)': (
        ActivityKind.moves,
        '/mnt/data/Pruno/Old',
      ),
      'Moved back /mnt/data/Pruno/Old → /home/me/Old': (
        ActivityKind.moves,
        '/home/me/Old',
      ),
      'Analyzed /home/me: 120.0 GB': (ActivityKind.analysis, '/home/me'),
      'Found 3 duplicate groups (1.2 GB reclaimable)': (
        ActivityKind.analysis,
        null,
      ),
      'Project folder added: /work': (ActivityKind.settings, '/work'),
      'Automation saved: cleanup off, low-space alert off': (
        ActivityKind.settings,
        null,
      ),
      'npm cache [/]: Freed 12.0 MB': (ActivityKind.cleaning, null),
      'Scan finished: 12 items found': (ActivityKind.cleaning, null),
      'Error: boom': (ActivityKind.errors, null),
      'Something new': (ActivityKind.other, null),
    };
    for (final MapEntry(key: message, value: want) in cases.entries) {
      final f = activityFacts(message);
      expect((f.kind, f.path), want, reason: message);
    }
  });

  test('log lines parse; other lines are skipped', () {
    final e = parseLogLine('2026-12-31T08:30:00.000  Cleaning started')!;
    expect(e.time, DateTime(2026, 12, 31, 8, 30));
    expect(e.message, 'Cleaning started');
    expect(parseLogLine('junk'), isNull);
    expect(parseLogLine('not-a-date  message'), isNull);
  });
}
