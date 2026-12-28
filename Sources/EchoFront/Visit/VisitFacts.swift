/// What a visit reads of the device it runs on and the person's choices, afresh each time it draws, so a name or a
/// shortcut chosen meanwhile shows at once.
package struct VisitFacts {
  /// This device's own name.
  package var name: String
  /// The device this is, which a sentence naming it says whole.
  package var here: Here
  /// The names and icons the person chose for this device and the Macs.
  package var looks: MacLooks
  /// Whether a visit opens with the stats showing.
  package var showsStats: Bool
  /// The shortcut that takes control and gives it back.
  package var shortcut: ControlShortcut
  /// What the device saves while it shows a Mac, and why; nil where the front end shows nothing of it.
  package var saving: SavingShown?
  /// Where files sent from a picker or pasted go on the Mac, as the person chose.
  package var sentFiles: SentFiles
  /// Whether a visit's first picture comes controlled where the Mac allows it, as Settings' Start in Control says.
  package var startsInControl: Bool
  /// The display each Mac always opens on, where the person chose one, by the Mac's ``ListedMac/choiceID``.
  package var keptDisplays: [String: KeptDisplay]

  /// Creates the facts.
  ///
  /// - Parameters:
  ///   - name: This device's own name.
  ///   - here: The device this is.
  ///   - looks: The names and icons chosen.
  ///   - showsStats: Whether a visit opens with the stats showing.
  ///   - shortcut: The control shortcut.
  ///   - saving: What the device saves, where it saves; none unless given.
  ///   - sentFiles: Where files sent or pasted go; placed where the person works unless given.
  ///   - startsInControl: Whether a visit's first picture comes controlled; watched unless given.
  ///   - keptDisplays: The display each Mac always opens on.
  package init(
    name: String,
    here: Here,
    looks: MacLooks,
    showsStats: Bool,
    shortcut: ControlShortcut,
    saving: SavingShown? = nil,
    sentFiles: SentFiles = .place,
    startsInControl: Bool = false,
    keptDisplays: [String: KeptDisplay]
  ) {
    self.name = name
    self.here = here
    self.looks = looks
    self.showsStats = showsStats
    self.shortcut = shortcut
    self.saving = saving
    self.sentFiles = sentFiles
    self.startsInControl = startsInControl
    self.keptDisplays = keptDisplays
  }
}
