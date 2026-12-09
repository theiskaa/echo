/// What a visit reads of the device it runs on and the person's choices, afresh each time it draws, so a name or a
/// shortcut chosen meanwhile shows at once.
package struct VisitFacts {
  /// This device's own name, as its certificate carries it.
  package var name: String
  /// The device this is, which a sentence naming it says whole.
  package var here: Here
  /// The names and icons the person chose for this device and the Macs.
  package var looks: MacLooks
  /// Whether a visit opens with the stats showing.
  package var showsStats: Bool
  /// The shortcut that takes control and gives it back, as a menu or help writes it: "⌘Esc".
  package var keys: String
  /// The same shortcut as a key cap writes it: "⌘ Esc".
  package var keysCapped: String

  /// Creates the facts.
  ///
  /// - Parameters:
  ///   - name: This device's own name.
  ///   - here: The device this is.
  ///   - looks: The names and icons chosen.
  ///   - showsStats: Whether a visit opens with the stats showing.
  ///   - keys: The control shortcut, as a menu writes it.
  ///   - keysCapped: The control shortcut, as a key cap writes it.
  package init(name: String, here: Here, looks: MacLooks, showsStats: Bool, keys: String, keysCapped: String) {
    self.name = name
    self.here = here
    self.looks = looks
    self.showsStats = showsStats
    self.keys = keys
    self.keysCapped = keysCapped
  }
}
