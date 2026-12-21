import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'relocation/relocation_models.dart';

/// Settings and the relocation manifest, stored as JSON in the app's
/// support folder. Writes go to a temp file first, then replace the
/// original, so a crash never leaves half a manifest.
class SettingsStore {
  SettingsStore({Directory? directory}) : _dir = directory;
  Directory? _dir;

  Future<Directory> _directory() async =>
      _dir ??= await getApplicationSupportDirectory();

  Future<File> _file(String name) async => File(p.join((await _directory()).path, name));

  Future<Map<String, dynamic>> _read(String name) async {
    final f = await _file(name);
    if (!await f.exists()) return {};
    try {
      return jsonDecode(await f.readAsString()) as Map<String, dynamic>;
    } on FormatException {
      return {};
    }
  }

  Future<void> _write(String name, Map<String, dynamic> data) async {
    final f = await _file(name);
    await f.parent.create(recursive: true);
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(const JsonEncoder.withIndent('  ').convert(data), flush: true);
    await tmp.rename(f.path);
  }

  Future<String?> targetRoot() async => (await _read('settings.json'))['targetRoot'] as String?;

  Future<void> setTargetRoot(String? root) async {
    final data = await _read('settings.json');
    data['targetRoot'] = root;
    await _write('settings.json', data);
  }

  Future<List<RelocationRecord>> relocations() async {
    final data = await _read('relocations.json');
    return [
      for (final r in (data['records'] as List? ?? const []))
        RelocationRecord.fromJson(r as Map<String, dynamic>),
    ];
  }

  Future<void> saveRelocations(List<RelocationRecord> records) =>
      _write('relocations.json', {'records': [for (final r in records) r.toJson()]});
}
