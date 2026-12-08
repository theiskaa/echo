import EchoLink

extension ListedMac {
  /// Whether it is a paired Mac that didn't answer and that no list shows online or offline. It may be asleep or away
  /// rather than not sharing, so it reads "Can't reach" and can still be opened, to hear why.
  package var isOutOfReach: Bool {
    pairedKey != nil && online == nil && sharing == false
  }
}
