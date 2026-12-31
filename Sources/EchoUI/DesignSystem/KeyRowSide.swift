/// Where the keys row's right side's keys stand on the row (``KeyRowFit``): More at the keys' card's trailing end, in
/// view however its keys scroll; every other key in the tools' card, in order. On the rails they are all in the tools'
/// card (``RailKeys``). Pure.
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
