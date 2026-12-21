import 'package:pruno/src/application/bloc/home/home_state.dart';
import 'package:pruno/src/application/core/base_bloc_event.dart';

class HomeEvent extends BaseBlocEvent {}

class NavigateTo extends HomeEvent {
  NavigateTo(this.tab);

  final HomeTab tab;
}

class RevealInFileManager extends HomeEvent {
  RevealInFileManager(this.path);

  final String path;
}
