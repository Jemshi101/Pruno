/// Parsers for what macOS and Linux tools report about drives. Plain
/// functions over tool output, so they can be tested with samples.
library;

import 'dart:convert';

import 'package:pruno/src/data/model/models.dart';

/// The top-level keys of a property list (`diskutil info -plist`), with
/// strings, booleans and integers as Dart values. Nested values are
/// skipped.
Map<String, Object> parsePlist(String xml) {
  final out = <String, Object>{};
  final body = RegExp(r'<dict>([\s\S]*)</dict>').firstMatch(xml)?[1] ?? '';
  // Only the outer dict's own entries: drop nested dicts and arrays.
  var flat = body;
  final nested = RegExp(r'<(dict|array)>[\s\S]*?</\1>');
  while (nested.hasMatch(flat)) {
    flat = flat.replaceAll(nested, '<skipped/>');
  }
  final entry = RegExp(
    r'<key>([^<]*)</key>\s*(?:<string>([^<]*)</string>|<integer>(-?\d+)</integer>|<(true|false)/>|<skipped/>)',
  );
  for (final m in entry.allMatches(flat)) {
    final key = m[1]!;
    if (m[2] != null) {
      out[key] = _unescape(m[2]!);
    } else if (m[3] != null) {
      out[key] = int.parse(m[3]!);
    } else if (m[4] != null) {
      out[key] = m[4] == 'true';
    }
  }
  return out;
}

String _unescape(String s) => s
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&apos;', "'")
    .replaceAll('&amp;', '&');

/// What `diskutil info -plist <mount>` says about a volume.
class VolumeFacts {
  const VolumeFacts({
    this.mediaType = MediaType.unknown,
    this.health = DriveHealth.unknown,
    this.fileSystem,
    this.caseSensitive,
    this.label,
  });

  final MediaType mediaType;
  final DriveHealth health;

  /// Lower case: `apfs`, `hfs`, `exfat`, `msdos`, `ntfs`, `ext4`, …
  final String? fileSystem;
  final bool? caseSensitive;
  final String? label;
}

VolumeFacts factsFromDiskutil(Map<String, Object> info) {
  final removable =
      info['RemovableMedia'] == true ||
      info['Removable'] == true ||
      info['Internal'] == false && info['Ejectable'] == true;
  final solid = info['SolidState'];
  final smart = info['SMARTStatus'] as String?;
  final name = info['FilesystemName'] as String? ?? '';
  return VolumeFacts(
    mediaType: removable
        ? MediaType.removable
        : solid == true
        ? MediaType.ssd
        : solid == false
        ? MediaType.hdd
        : MediaType.unknown,
    health: switch (smart) {
      'Verified' => DriveHealth.healthy,
      'Failing' => DriveHealth.unhealthy,
      'About to Fail' => DriveHealth.warning,
      _ => DriveHealth.unknown,
    },
    fileSystem: (info['FilesystemType'] as String?)?.toLowerCase(),
    caseSensitive: name.isEmpty ? null : name.contains('Case-sensitive'),
    label: info['VolumeName'] as String?,
  );
}

/// What `lsblk -J -b -o NAME,MOUNTPOINTS,FSTYPE,ROTA,RM,TRAN,LABEL`
/// says, by mount point. A partition inherits rotation and removability
/// from its disk.
Map<String, VolumeFacts> parseLsblk(String json) {
  final out = <String, VolumeFacts>{};
  bool flag(Object? v) => v == true || v == '1' || v == 1;

  void visit(Map<String, dynamic> dev, {bool? rota, bool? removable}) {
    final r = dev.containsKey('rota') ? flag(dev['rota']) : rota;
    final rm =
        (dev.containsKey('rm') ? flag(dev['rm']) : removable ?? false) ||
        dev['tran'] == 'usb';
    final mounts = [
      ...?(dev['mountpoints'] as List?)?.whereType<String>(),
      if (dev['mountpoint'] is String) dev['mountpoint'] as String,
    ];
    for (final m in mounts) {
      out[m] = VolumeFacts(
        mediaType: rm
            ? MediaType.removable
            : r == null
            ? MediaType.unknown
            : r
            ? MediaType.hdd
            : MediaType.ssd,
        fileSystem: (dev['fstype'] as String?)?.toLowerCase(),
        // ext4, btrfs, xfs: case-sensitive; vfat, exfat, ntfs: not.
        caseSensitive: switch ((dev['fstype'] as String?)?.toLowerCase()) {
          'vfat' || 'exfat' || 'ntfs' || 'ntfs3' || 'fuseblk' => false,
          null => null,
          _ => true,
        },
        label: dev['label'] as String?,
      );
    }
    for (final child in (dev['children'] as List? ?? const [])) {
      visit(child as Map<String, dynamic>, rota: r, removable: rm);
    }
  }

  final root = jsonDecode(json) as Map<String, dynamic>;
  for (final dev in (root['blockdevices'] as List? ?? const [])) {
    visit(dev as Map<String, dynamic>);
  }
  return out;
}

/// SMART health from `smartctl -H` output, or unknown.
DriveHealth healthFromSmartctl(String output) {
  if (output.contains('PASSED') || output.contains(': OK')) {
    return DriveHealth.healthy;
  }
  if (output.contains('FAILED')) return DriveHealth.unhealthy;
  return DriveHealth.unknown;
}

/// Filesystems that can't hold Unix permissions or symlinks well: moving
/// caches there loses the executable bit of tools, and links can't be
/// created on them.
bool isLimitedFileSystem(String? fs) => const {
  'exfat',
  'msdos',
  'vfat',
  'fat',
  'fat32',
  'ntfs',
  'ntfs3',
  'fuseblk',
}.contains(fs?.toLowerCase());

/// Quotes [s] for a POSIX shell.
String shellQuote(String s) => "'${s.replaceAll("'", r"'\''")}'";

/// Joins [scripts] into one shell script that runs each in turn and prints
/// a line with each one's exit code.
String elevatedBatch(List<String> scripts) => [
  for (var i = 0; i < scripts.length; i++)
    '( ${scripts[i]} ) >/dev/null 2>&1; echo "__pruno_exit_$i=\$?"',
].join('\n');

/// The exit codes printed by [elevatedBatch]; a missing one counts as 1.
List<int> parseElevatedBatch(String output, int count) {
  final codes = List<int>.filled(count, 1);
  for (final m in RegExp(r'__pruno_exit_(\d+)=(\d+)').allMatches(output)) {
    final i = int.parse(m[1]!);
    if (i < count) codes[i] = int.parse(m[2]!);
  }
  return codes;
}
