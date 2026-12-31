/// Where the card of what the person says stands in full screen, as they last dragged it. Kept by its word, so none is
/// ever renamed.
public enum TalkEdge: String, CaseIterable, Sendable {
  /// At the glass's foot.
  case bottom
  /// At its top, over the Mac's menu bar.
  case top

  /// The other one.
  public var across: TalkEdge {
    switch self {
    case .bottom: .top
    case .top: .bottom
    }
  }
}
