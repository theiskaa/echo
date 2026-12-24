/// Where a key of a scrolling middle stands against the part of it in view.
enum KeyRowCutSide: Equatable {
  /// It shows whole.
  case inView
  /// It is cut at the leading edge, or before it.
  case before
  /// It is cut at the trailing edge, or after it.
  case after
}
