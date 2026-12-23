import 'package:pruno/src/application/core/base_bloc_event.dart';
import 'package:pruno/src/data/links/link_models.dart';

class LinksEvent extends BaseBlocEvent {}

/// Reads the links Pruno made.
class LoadLinks extends LinksEvent {}

/// The folder or file the link opens.
class SetLinkTarget extends LinksEvent {
  SetLinkTarget(this.path);

  final String path;
}

/// The folder the link goes in; its name defaults to the target's name.
class SetLinkFolder extends LinksEvent {
  SetLinkFolder(this.folder);

  final String folder;
}

class SetLinkName extends LinksEvent {
  SetLinkName(this.name);

  final String name;
}

/// An existing folder or file the link replaces.
class SetLinkReplacing extends LinksEvent {
  SetLinkReplacing(this.path);

  final String path;
}

class SetHardLink extends LinksEvent {
  SetHardLink(this.hard);

  final bool hard;
}

/// Creates the link as chosen. With [hard], makes a hard link instead.
class CreateLink extends LinksEvent {
  CreateLink({this.hard});

  final bool? hard;
}

class RemoveLink extends LinksEvent {
  RemoveLink(this.record);

  final LinkRecord record;
}

class RevealPath extends LinksEvent {
  RevealPath(this.path);

  final String path;
}
