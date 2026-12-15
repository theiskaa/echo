import EchoLink

extension PairedMac {
  /// What Settings on a Mac sends for it, to forget it or to let it hear: its key alone.
  package var rowID: String {
    key.bytes.base64EncodedString()
  }

  /// Its row among the Macs allowed to open this one, apart from its row among those this one opens.
  package var allowedRowID: String {
    "allowed " + rowID
  }

  /// Its row among the Macs this one opens, apart from its row among those allowed to open this one.
  package var openedRowID: String {
    "opened " + rowID
  }

  /// What the main window, the home and Settings on iOS keep it by (``ListedMac/choiceID(key:)``).
  package var choiceID: String {
    ListedMac.choiceID(key: key)
  }
}
