@testable import EchoLink

extension MacDirectory {
  /// Every address one look asks of the directory as it is, in turn, until nothing is left to ask: each the next
  /// address, which is then not asked again, and one that spends an ask leaves the look one fewer.
  ///
  /// - Parameters:
  ///   - asked: Addresses already asked.
  ///   - othersLeft: How many more Macs that aren't paired may be asked.
  ///   - tailnetHeard: Whether the tailnet's list may be asked.
  ///   - networkHeard: Whether this network's browse may be asked.
  /// - Returns: The addresses, in the order the look asks them.
  func look(
    besides asked: Set<String> = [],
    othersLeft: Int = othersAsked,
    tailnetHeard: Bool = true,
    networkHeard: Bool = true
  ) -> [String] {
    var asked = asked
    var left = othersLeft
    var asks: [String] = []
    while let address = nextAddress(
      besides: asked,
      othersLeft: left,
      tailnetHeard: tailnetHeard,
      networkHeard: networkHeard
    ) {
      asked.insert(address)
      let ask = ask(address)
      if ask.spends {
        left -= 1
      }
      asks.append(address)
    }
    return asks
  }
}
