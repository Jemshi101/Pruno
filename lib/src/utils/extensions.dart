/// Formats a byte count as B, KB, MB, GB or TB.
String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  const units = ['KB', 'MB', 'GB', 'TB'];
  var value = bytes / 1024;
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  return '${value.toStringAsFixed(value >= 100 ? 0 : 1)} ${units[unit]}';
}

extension DateTimeFormat on DateTime {
  String _two(int n) => n.toString().padLeft(2, '0');

  /// 2026-12-21
  String toDateString() => '$year-${_two(month)}-${_two(day)}';

  /// 2026-12-21 14:05
  String toDateTimeString() =>
      '${toDateString()} ${_two(hour)}:${_two(minute)}';

  /// 14:05:09
  String toTimeString() => '${_two(hour)}:${_two(minute)}:${_two(second)}';
}
