import EchoWire

/// How many let goes this viewer put on their way to the shared Mac in a session, so the Mac's word that a let go sent
/// nothing copied (``NothingCopied``) is taken only as the answer to the newest: one that answers an older let go,
/// while a newer one is on its way, says nothing of the newer. Pure.
struct LetGoTally: Equatable, Sendable {
  // The let goes put on their way on this link.
  private var put: UInt32 = 0

  /// A let go was put on its way.
  mutating func letGo() {
    put &+= 1
  }

  /// The session went on over another link, on which the let go put in place of everything waiting is the first.
  mutating func handedOver() {
    put = 1
  }

  /// Whether the Mac's word answers the newest let go put on its way.
  ///
  /// - Parameter nothing: The Mac's word.
  /// - Returns: Whether it does.
  func answers(_ nothing: NothingCopied) -> Bool {
    nothing.heard == put
  }
}
