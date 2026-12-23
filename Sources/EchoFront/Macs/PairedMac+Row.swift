import EchoLink

extension PairedMac {
  /// Its card in Settings on a Mac, and what Settings sends to forget it or to let it hear: its key alone.
  package var rowID: String {
    key.bytes.base64EncodedString()
  }

  /// What the main window, the home and Settings on iOS keep it by (``ListedMac/choiceID(key:)``).
  package var choiceID: String {
    ListedMac.choiceID(key: key)
  }
}
