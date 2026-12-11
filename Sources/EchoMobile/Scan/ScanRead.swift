import EchoLink
import EchoWire

/// What a read means: the text the camera read off a code, as ``ScanRule`` takes it.
nonisolated enum ScanRead: Equatable {
  /// The text isn't an Echo code's, or it names somewhere a dial may not go. The scanner keeps going and says so;
  /// nothing is opened, whatever the text is.
  case notEcho
  /// A code from a newer Echo than this one, which says to update.
  case newer
  /// A code for a Mac this device is paired with, or for another key where a paired Mac is: that Mac opens as Open
  /// opens it, expecting the key it was paired with, and carrying the code.
  case open(PairedMac, Invite)
  /// A code for a Mac this device doesn't know: it pairs by the code.
  case pair(Invite)

  /// Whether a visit follows the read, so the scanning is over.
  var opensVisit: Bool {
    switch self {
    case .notEcho, .newer: false
    case .open, .pair: true
    }
  }
}
