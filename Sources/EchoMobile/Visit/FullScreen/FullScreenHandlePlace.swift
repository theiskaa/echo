import EchoUI

/// Where the handle that brings full screen's sides stands, in the order Settings lists it. Each is kept by its word,
/// so none is ever renamed.
nonisolated enum FullScreenHandlePlace: String, CaseIterable, Sendable {
  /// At the trailing side.
  case trailing
  /// At the leading side.
  case leading
  /// Nowhere: only a finger slid in from a side brings them.
  case hidden

  /// The side it stands at; nil for none.
  var side: StageStand.Side? {
    switch self {
    case .trailing: .trailing
    case .leading: .leading
    case .hidden: nil
    }
  }
}
