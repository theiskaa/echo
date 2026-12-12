/// A paired Mac as it shows outside the window: what an ask names it by, and the name and symbol the person knows
/// it by here. Nothing of where it is reached or of its key but the id.
nonisolated struct GlanceMac: Equatable, Sendable {
  /// What tells it apart, the same wherever a look finds it: its ``ListedMac/choiceID``.
  var id: String
  /// The name chosen for it here, else its own.
  var name: String
  /// The SF Symbol of the icon chosen for it here, else the one its name suggests.
  var symbol: String
}
