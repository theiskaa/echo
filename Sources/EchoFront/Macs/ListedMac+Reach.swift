import EchoLink

extension ListedMac {
  /// Whether it didn't answer and no list shows it online or offline. It may be asleep or away rather than not
  /// sharing, so it reads "Can't reach" and can still be opened, to hear why.
  package var isOutOfReach: Bool {
    online == nil && sharing == false
  }
}
