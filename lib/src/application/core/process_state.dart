enum ProcessStatus { initial, busy, completed, error }

class ProcessState {
  final ProcessStatus status;
  final String? errorMsg;
  final String? message;

  ProcessState.initial({
    this.errorMsg,
    this.message,
  }) : status = ProcessStatus.initial;

  ProcessState.busy({
    this.errorMsg,
    this.message,
  }) : status = ProcessStatus.busy;

  ProcessState.completed({
    this.errorMsg,
    this.message,
  }) : status = ProcessStatus.completed;

  ProcessState.error({
    this.errorMsg,
    this.message,
  }) : status = ProcessStatus.error;

  bool get isBusy => status == ProcessStatus.busy;
}
