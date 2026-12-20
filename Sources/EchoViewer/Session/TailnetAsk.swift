import EchoWire

/// One session's ask for the shared Mac's tailnet's Macs: asked once, so only one answer is taken, and only once the
/// shared Mac's own routes came, as it sends them first, so a Mac at one of its own addresses, the same Mac under
/// another name, is always left out. An answer before the ask or before the routes, and any after the one taken, is
/// ignored, and nothing is read or kept for it.
struct TailnetAsk {
  // Whether the ask was sent.
  private var asked = false
  // Whether the ask was sent and no answer has been taken yet.
  private var waiting = false
  // The shared Mac's own routes as it last said them this session: at most a message's worth, each list replacing
  // the one before.
  private var own: Set<TailnetRoute>?

  /// Whether to send the ask now: only the first time, and from then on an answer is awaited.
  ///
  /// - Returns: True the first time only.
  mutating func ask() -> Bool {
    guard !asked else {
      return false
    }
    asked = true
    waiting = true
    return true
  }

  /// The shared Mac said its own routes, in place of any it said before.
  ///
  /// - Parameter routes: Its routes.
  mutating func heard(_ routes: Routes) {
    own = Set(routes.list)
  }

  /// The Macs to keep from an answer: none unless the ask is waiting and the shared Mac's routes came, and never one
  /// at one of those routes.
  ///
  /// - Parameter macs: The answer.
  /// - Returns: The Macs, or nil when the answer isn't taken.
  mutating func answer(_ macs: TailnetMacs) -> [TailnetMac]? {
    guard waiting, let own else {
      return nil
    }
    waiting = false
    return macs.list.filter { !own.contains($0.route) }
  }
}
