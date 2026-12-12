import EchoWire

/// One session's ask for the shared Mac's tailnet's Macs: asked once, so only the first answer after the ask is taken
/// and any other is ignored, and never a Mac at one of the shared Mac's own addresses, as it would be the same Mac
/// under another name.
struct TailnetAsk {
  // Whether the ask was sent and no answer has come yet.
  private var waiting = false
  // The shared Mac's own routes, as it said them this session.
  private var own: Set<TailnetRoute> = []

  /// The ask was sent.
  mutating func sent() {
    waiting = true
  }

  /// The shared Mac said its own routes.
  ///
  /// - Parameter routes: Its routes.
  mutating func heard(_ routes: Routes) {
    own.formUnion(routes.list)
  }

  /// The Macs to keep from an answer: none unless it is the first since the ask, and never one at the shared Mac's own
  /// addresses, as said this session or kept from before.
  ///
  /// - Parameters:
  ///   - macs: The answer.
  ///   - kept: The shared Mac's routes kept from before.
  /// - Returns: The Macs, or nil when the answer isn't taken.
  mutating func answer(_ macs: TailnetMacs, kept: [TailnetRoute]) -> [TailnetMac]? {
    guard waiting else {
      return nil
    }
    waiting = false
    let mine = own.union(kept)
    return macs.list.filter { !mine.contains($0.route) }
  }
}
