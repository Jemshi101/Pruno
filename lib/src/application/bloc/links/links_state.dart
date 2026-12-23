import 'package:path/path.dart' as p;
import 'package:pruno/src/application/core/base_bloc_state.dart';
import 'package:pruno/src/data/links/link_models.dart';

class LinksState extends BaseBlocState {
  LinksState({
    this.target,
    this.folder,
    this.name = '',
    this.hard = false,
    this.check,
    this.busy = false,
    this.records = const [],
    this.health = const {},
  });

  /// The folder or file the link opens.
  final String? target;

  /// The folder the link goes in.
  final String? folder;

  /// The link's name inside [folder].
  final String name;

  /// Make a hard link (files on the same drive only).
  final bool hard;

  /// What Pruno found out about the chosen paths; null until both are set.
  final LinkCheck? check;
  final bool busy;
  final List<LinkRecord> records;

  /// Health by record id.
  final Map<String, LinkHealth> health;

  /// Where the link will be made, or null until a folder and name are set.
  String? get linkPath => folder == null || name.trim().isEmpty
      ? null
      : p.join(folder!, name.trim());

  bool get canCreate => !busy && (check?.canCreate ?? false);

  /// A hard link can be offered: the target is a file on the link's drive.
  bool get hardLinkPossible =>
      check != null && !check!.targetIsFolder && check!.sameDrive;

  @override
  LinksState copyWith({
    String? target,
    String? folder,
    String? name,
    bool? hard,
    LinkCheck? check,
    bool clearCheck = false,
    bool? busy,
    List<LinkRecord>? records,
    Map<String, LinkHealth>? health,
  }) {
    return LinksState(
      target: target ?? this.target,
      folder: folder ?? this.folder,
      name: name ?? this.name,
      hard: hard ?? this.hard,
      check: clearCheck ? null : check ?? this.check,
      busy: busy ?? this.busy,
      records: records ?? this.records,
      health: health ?? this.health,
    );
  }
}
