import 'package:pruno/src/application/core/base_bloc_state.dart';

enum HomeTab { drives, cleanUp, explore, relocate, links, activity, settings }

class HomeState extends BaseBlocState {
  HomeState({this.tab = HomeTab.drives});

  final HomeTab tab;

  @override
  HomeState copyWith({HomeTab? tab}) {
    return HomeState(tab: tab ?? this.tab);
  }
}
