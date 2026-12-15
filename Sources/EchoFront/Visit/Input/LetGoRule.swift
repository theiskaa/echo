/// When the device lets go of the other Mac, so the Mac lets go of everything held there and answers with what was
/// copied there: once as the device stops holding it, whether control stopped, the window went out of front or the
/// session went, however many of those come together; again only after it held the Mac once more; and as the visit is
/// paused or left, while it still holds the Mac, or control was taken or anything sent since the last let go. A visit
/// only watched never lets go. Pure.
package struct LetGoRule: Equatable, Sendable {
  /// Whether the device holds the other Mac: controlling it, with the window in front.
  package private(set) var holds = false
  /// Whether anything went to the Mac since the last let go, which a let go then answers afresh.
  package private(set) var sentSince = false
  // Whether a let go is owed as the visit ends: control was taken, or something sent, since the last.
  private var owes = false

  /// Creates the rule, holding nothing and owing nothing.
  package init() {}

  /// Whether the device holds the other Mac now, as control, the window's place and the session say.
  ///
  /// - Parameter holds: Whether it does.
  /// - Returns: Whether a let go goes: only as it stops holding the Mac.
  package mutating func hold(_ holds: Bool) -> Bool {
    defer { self.holds = holds }
    return self.holds && !holds
  }

  /// The person took control in the visit.
  package mutating func took() {
    owes = true
  }

  /// Something other than a let go went to the Mac.
  package mutating func sent() {
    sentSince = true
    owes = true
  }

  /// A let go went.
  package mutating func wentOut() {
    sentSince = false
    owes = false
  }

  /// The visit is paused or left: the device holds the Mac no more.
  ///
  /// - Returns: Whether a let go goes: while it still held the Mac, or one is owed.
  package mutating func ending() -> Bool {
    defer { holds = false }
    return holds || owes
  }
}
