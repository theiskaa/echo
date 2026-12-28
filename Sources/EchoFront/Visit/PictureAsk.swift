/// A picture asked for again, as one that stopped is, while the ask is on its way, started or not: it is over once a
/// newer picture draws, or once that one stops too.
struct PictureAsk {
  /// The picture last drawn as it was asked for; nil when none was.
  var over: UInt32?
  /// Whether the lid opened or the Mac unlocked meanwhile, so it is asked for once more if this one stops too: the
  /// Mac's display may not have been on yet when it was asked for.
  var isOwed = false
}
