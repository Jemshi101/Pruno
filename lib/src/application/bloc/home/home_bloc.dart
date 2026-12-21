import 'package:pruno/src/application/bloc/home/home_event.dart';
import 'package:pruno/src/application/bloc/home/home_state.dart';
import 'package:pruno/src/application/core/base_bloc.dart';
import 'package:pruno/src/data/drives/drive_repository.dart';
import 'package:pruno/src/utils/guard.dart';

class HomeBloc extends BaseBloc<HomeEvent, HomeState, HomeUIEvent> {
  final DriveRepository driveRepository;

  HomeBloc({required this.driveRepository}) : super(HomeState()) {
    on<NavigateTo>((event, emit) => emit(state.copyWith(tab: event.tab)));
    on<RevealInFileManager>(
      (event, emit) => Guard.runAsync(() => driveRepository.reveal(event.path)),
    );
  }
}

class HomeUIEvent extends BaseUIEvent {}
