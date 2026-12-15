/// Where the keys row's right side's keys stand, on the row (``KeyRowFit``) and on the rail (``RailKeys``): More at the
/// keys' card's trailing end, in view however its keys scroll; the tools' card, the arrows and any key placed beside
/// them; and the on-screen keyboard's key in a round glass of its own at the far end. Pure.
struct KeyRowSide: Equatable {
  /// The keys fixed at the keys' card's trailing end: More.
  var fixed: [KeyRowKey]
  /// The tools' card's keys, in order.
  var tools: [KeyRowKey]
  /// The key in a circle of its own at the row's far end: the on-screen keyboard's; nil without it.
  var circle: KeyRowKey?

  /// The places of the right side's keys.
  ///
  /// - Parameter right: The row's right side's keys, in order (``KeyRowState/right``).
  init(_ right: [KeyRowKey]) {
    fixed = right.filter { $0 == .more }
    circle = right.first { $0 == .keyboard }
    tools = right.filter { $0 != .more && $0 != .keyboard }
  }
}
