/// How a deadline's race was settled (``withDeadline(_:failure:cancelled:endingOn:pause:lost:_:)``): by the work, with
/// its value or its error, or by the wait ending first, with the error that ended it.
enum DeadlineOutcome<Value: Sendable, Failure: Error>: Sendable {
  /// The work finished first.
  case worked(Result<Value, Failure>)
  /// The time ran out, an early error came, or the caller was cancelled, before the work finished.
  case ended(Failure)
}
