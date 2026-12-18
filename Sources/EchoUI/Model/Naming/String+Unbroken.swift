extension String {
  /// The words with spaces no line breaks at, so "MacBook Pro" or "471 905" stands whole on one line rather than half
  /// on the next. They are as wide as before.
  package var unbroken: String {
    replacingOccurrences(of: " ", with: "\u{00A0}")
  }

  /// A name or a code as a sentence holds it: whole on iOS, where text grows and a break falls inside a name often,
  /// and as it is on the Mac.
  package var inSentence: String {
    Platform.pick(mac: self, mobile: unbroken)
  }

  /// The words with a line free to break after each of their dots, so an address a line can't hold, such as
  /// "studio.example.ts.net", goes on as "studio.example." and "ts.net" rather than cut through "ts". They look and
  /// read as before.
  package var breakingAtDots: String {
    replacingOccurrences(of: ".", with: ".\u{200B}")
  }
}
