import EchoLink
import EchoModel

extension MacEdit {
  /// Starts changing a listed Mac's name and icon from what is chosen for it now, kept by its ``ListedMac/choiceID``.
  ///
  /// - Parameters:
  ///   - mac: The Mac.
  ///   - place: Where it is being changed.
  ///   - looks: The names and icons kept.
  /// - Returns: The draft.
  package static func renaming(_ mac: ListedMac, at place: EditPlace, looks: MacLooks) -> MacEdit {
    MacEdit(.other(id: mac.choiceID), place: place, own: mac.name, look: looks.look(of: mac))
  }

  /// Starts changing a paired Mac's name and icon from what is chosen for it now, kept by its ``PairedMac/choiceID``.
  ///
  /// - Parameters:
  ///   - mac: The Mac.
  ///   - place: Where it is being changed.
  ///   - looks: The names and icons kept.
  /// - Returns: The draft.
  package static func renaming(_ mac: PairedMac, at place: EditPlace, looks: MacLooks) -> MacEdit {
    MacEdit(.other(id: mac.choiceID), place: place, own: mac.name, look: looks.look(of: mac))
  }
}
