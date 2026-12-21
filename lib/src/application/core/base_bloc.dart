import 'package:bloc/bloc.dart';
import 'package:pruno/src/application/core/base_bloc_event.dart';
import 'package:pruno/src/application/core/base_bloc_state.dart';
import 'package:pruno/src/utils/string_utils.dart';
import 'package:rxdart/rxdart.dart';
import 'package:tuple/tuple.dart';

abstract class BaseBloc<
  Event extends BaseBlocEvent,
  State extends BaseBlocState,
  UIEvent extends BaseUIEvent
>
    extends Bloc<Event, State> {
  final _event = PublishSubject<UIEvent>();
  final _message = PublishSubject<Tuple2<String, int>>();
  final _dialogMessage = PublishSubject<String>();
  bool _isDisposed = false;

  BaseBloc(super.initialState);

  Stream<UIEvent> get eventStream => _event;

  void publish(UIEvent event) {
    if (!_event.isClosed) _event.add(event);
  }

  Stream<Tuple2<String, int>> get message => _message;

  Stream<String> get dialogMessage => _dialogMessage;

  void showMessage(String message, {int seconds = 3}) {
    if (!_message.isClosed) _message.add(Tuple2(message, seconds));
  }

  void showMessageDialog(String? message) {
    if (!_dialogMessage.isClosed && StringUtils.isNotNullAndEmpty(message)) {
      _dialogMessage.add(message!);
    }
  }

  bool get isDisposed => _isDisposed;

  @override
  Future<void> close() {
    _event.close();
    _message.close();
    _dialogMessage.close();
    _isDisposed = true;
    return super.close();
  }
}

abstract class BaseUIEvent {}
