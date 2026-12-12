import EchoLink
import EchoWire

/// A fetch the link cut, kept to be taken up: what was wanted, the offer it came as, where it is written, and what
/// came of it.
struct FetchHeld {
  /// What was wanted.
  let wanted: FetchWanted
  /// The offer its transfer began with.
  let offer: FileOffer
  /// Where it is written.
  let into: FetchInto
  /// What came of it before the cut.
  let partial: PartialArrival
}
