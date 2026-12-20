/// Whether the items of the menu named for the visited Mac reach it now, and why not while they don't: all a menu asks
/// as it checks them, without their titles.
package struct MacItemsAvailability: Equatable {
  /// Why the items don't apply now; nil while they reach the Mac.
  package var reason: String?

  /// Whether the items reach the Mac now.
  package var sends: Bool {
    reason == nil
  }
}
