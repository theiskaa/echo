import EchoLink

/// What forgetting a paired Mac clears of what was chosen for it here: the name and icon chosen for it, and each choice
/// a front end keeps for a Mac beside them, under its key and under the address it was kept by before it was paired.
/// Each front end names the choices it keeps, so one that keeps more clears more. Pure.
package struct ForgetRule: Equatable, Sendable {
  /// A choice kept for a Mac beside its name and icon.
  package enum Extra: Equatable, Sendable {
    /// How fingers point on its picture.
    case pointing
    /// The zoom each of its displays was left at.
    case zooms
    /// Whether it types in Line.
    case lines
  }

  /// One extra to clear, under one key it may be kept by.
  package struct Cleared: Equatable, Sendable {
    /// The choice.
    package let extra: Extra
    /// The key.
    package let key: String
  }

  /// The choices this front end keeps for a Mac beside its name and icon, which go with it.
  package let extras: [Extra]

  /// A rule clearing the name and icon chosen for a Mac, and these.
  ///
  /// - Parameter extras: The choices kept for a Mac beside its name and icon.
  package init(extras: [Extra]) {
    self.extras = extras
  }

  /// Every key a choice for `mac` may be kept by: its ``PairedMac/choiceID``, then the address it was opened at.
  ///
  /// - Parameter mac: The Mac.
  /// - Returns: The keys.
  package static func keys(of mac: PairedMac) -> [String] {
    [mac.choiceID, mac.address].compactMap(\.self)
  }

  /// Whether a Mac one way of pairing was forgotten for is paired neither way now, so what was chosen for it goes: a
  /// Mac another may both open and be let in by stays paired the other way.
  ///
  /// - Parameters:
  ///   - mac: The Mac as it was before the Forget.
  ///   - paired: The paired Macs as read after it.
  /// - Returns: Whether it is gone.
  package static func isGone(_ mac: PairedMac, from paired: [PairedMac]) -> Bool {
    !paired.contains { $0.key == mac.key }
  }

  /// Whether forgetting `mac` ends the visit first: it does while a visit to it is under way.
  ///
  /// - Parameters:
  ///   - mac: The Mac to forget, as listed.
  ///   - visit: The visit, if any.
  /// - Returns: Whether the visit ends.
  package static func endsVisit(_ mac: ListedMac, visit: VisitShown?) -> Bool {
    guard let visit, !visit.ended else {
      return false
    }
    return visit.visits(mac)
  }

  /// Forgets the name and icon chosen for `mac`, and those chosen at its address before it was paired.
  ///
  /// - Parameters:
  ///   - mac: The Mac as it was before the Forget.
  ///   - looks: The names and icons chosen.
  package func forget(_ mac: PairedMac, in looks: inout MacLooks) {
    looks.forget(mac.choiceID, at: mac.address)
  }

  /// The extras to clear for `mac`, each under each key it may be kept by, key by key.
  ///
  /// - Parameter mac: The Mac as it was before the Forget.
  /// - Returns: What to clear, in order.
  package func cleared(_ mac: PairedMac) -> [Cleared] {
    Self.keys(of: mac)
      .flatMap { key in extras.map { Cleared(extra: $0, key: key) } }
  }
}
