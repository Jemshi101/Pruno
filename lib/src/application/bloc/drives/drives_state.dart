import 'package:pruno/src/application/core/base_bloc_state.dart';
import 'package:pruno/src/data/model/models.dart';

class DrivesState extends BaseBlocState {
  DrivesState({
    this.drives,
    this.loadError,
    this.isElevated = true,
    this.chosen,
    this.fullDiskAccess,
  });

  /// Null until the first read finishes.
  final List<DriveInfo>? drives;
  final String? loadError;
  final bool isElevated;

  /// Drives the user picked, or null for "the system drive".
  final Set<String>? chosen;

  /// macOS: false when Pruno cannot read every folder. Null elsewhere.
  final bool? fullDiskAccess;

  List<DriveInfo> get driveList => drives ?? const [];

  /// The drives to scan: the user's choice, or the system drive.
  Set<String> get selection =>
      chosen ??
      {
        for (final d in driveList)
          if (d.isSystem) d.root,
      };

  @override
  DrivesState copyWith({
    List<DriveInfo>? drives,
    String? loadError,
    bool clearLoadError = false,
    bool? isElevated,
    Set<String>? chosen,
    bool? fullDiskAccess,
  }) {
    return DrivesState(
      drives: drives ?? this.drives,
      loadError: clearLoadError ? null : (loadError ?? this.loadError),
      isElevated: isElevated ?? this.isElevated,
      chosen: chosen ?? this.chosen,
      fullDiskAccess: fullDiskAccess ?? this.fullDiskAccess,
    );
  }
}
