/// The row the person chose in a list of Macs, kept by what stays the same wherever a look finds a Mac.
package enum Chosen: Equatable {
  /// A Mac, by its ``ListedMac/choiceID``.
  case mac(choiceID: String)
  /// Add a Device.
  case add
}
