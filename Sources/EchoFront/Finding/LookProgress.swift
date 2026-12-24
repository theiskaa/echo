import EchoLink

/// How far one look has come: which of its lists came, the addresses it asked, and how many Macs that aren't paired it
/// may still ask. Until this network's browse came, only half of those may be asked, so a list's fast answers never
/// spend the asks a Mac heard nearby needs.
struct LookProgress {
  /// The Macs that aren't paired one look asks before this network's browse came.
  static let othersBeforeNetwork = MacDirectory.othersAsked / 2

  /// The addresses asked, each as it was asked.
  private(set) var asked: Set<String> = []
  /// Whether this look's browse of this network came.
  private(set) var networkHeard = false
  private var tailnetHeard = false
  private var othersLimit = othersBeforeNetwork
  private var othersAsked = 0

  /// The address to ask next, as the directory is now: the tailnet's Macs only once this look's list came, and this
  /// network's only once its browse did.
  ///
  /// - Parameter directory: The directory as it is now.
  /// - Returns: The address, or nil when nothing is left to ask now.
  func nextAddress(in directory: MacDirectory) -> String? {
    directory.nextAddress(
      besides: asked,
      othersLeft: othersLimit - othersAsked,
      tailnetHeard: tailnetHeard,
      networkHeard: networkHeard
    )
  }

  /// Notes an address asked, spending an ask when asking it does.
  ///
  /// - Parameter ask: The ask.
  mutating func note(_ ask: MacAsk) {
    asked.insert(ask.address)
    if ask.spends {
      othersAsked += 1
    }
  }

  /// Notes that this look's list of the tailnet's Macs came.
  mutating func heardTailnet() {
    tailnetHeard = true
  }

  /// Notes that this look's browse of this network came: every ask a look has may be spent from now on.
  mutating func heardNetwork() {
    networkHeard = true
    othersLimit = MacDirectory.othersAsked
  }
}
