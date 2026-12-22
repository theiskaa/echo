/// Where the keys row's right side's keys stand, on the row (``KeyRowFit``) and on the rails (``RailKeys``): More at
/// the keys' card's trailing end, in view however its keys scroll; every other key in the tools' card, in order: on an
/// iPhone Actions, the arrows and the on-screen keyboard's key, and any key placed before them. On the rails More
/// stands in the tools' card too, under Actions (``RailKeys``). Pure.
struct KeyRowSide: Equatable {
  /// The keys fixed at the keys' card's trailing end: More.
  var fixed: [KeyRowKey]
  /// The tools' card's keys, in order.
  var tools: [KeyRowKey]

  /// The places of the right side's keys.
  ///
  /// - Parameter right: The row's right side's keys, in order (``KeyRowState/right``).
  init(_ right: [KeyRowKey]) {
    fixed = right.filter { $0 == .more }
    tools = right.filter { $0 != .more }
  }
}
