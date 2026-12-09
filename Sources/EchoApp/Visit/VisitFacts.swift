import EchoFront

/// What a visit reads of the device it runs on and the person's choices, afresh each time it draws, so a name or a
/// shortcut chosen meanwhile shows at once.
struct VisitFacts {
  /// This device's own name, as its certificate carries it.
  var name: String
  /// The device this is, which a sentence naming it says whole.
  var here: Here
  /// The names and icons the person chose for this device and the Macs.
  var looks: MacLooks
  /// Whether a visit opens with the stats showing.
  var showsStats: Bool
  /// The shortcut that takes control and gives it back, as a menu or help writes it: "⌘Esc".
  var keys: String
  /// The same shortcut as a key cap writes it: "⌘ Esc".
  var keysCapped: String
}
