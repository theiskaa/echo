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
  /// The shortcut that takes control and gives it back.
  package var shortcut: ControlShortcut
  /// What the device saves while it shows a Mac, where it saves; nil on a Mac, which shows nothing of it, nor the data
  /// the visit has used.
  package var saving: SavingShown?

  /// Creates the facts.
  ///
  /// - Parameters:
  ///   - name: This device's own name.
  ///   - here: The device this is.
  ///   - looks: The names and icons chosen.
  ///   - showsStats: Whether a visit opens with the stats showing.
  ///   - shortcut: The control shortcut.
  ///   - saving: What the device saves, where it saves; none unless given.
  package init(
    name: String,
    here: Here,
    looks: MacLooks,
    showsStats: Bool,
    shortcut: ControlShortcut,
    saving: SavingShown? = nil
  ) {
    self.name = name
    self.here = here
    self.looks = looks
    self.showsStats = showsStats
    self.shortcut = shortcut
    self.saving = saving
  }
}
