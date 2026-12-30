import SwiftUI

/// The dark round chip a button of Echo's own stands on over the other computer's picture, as the speaker
/// (``SoundButton``) and Full Screen (``FullScreenButton``): it reaches a touch's width each way, though it draws
/// smaller, and is laid out at the size it draws.
struct PictureChip: ViewModifier {
  // The room its reach goes past what it draws, each way.
  private static let reachRoom = (ViewerLayout.soundReach - ViewerLayout.soundButton) / 2

  func body(content: Content) -> some View {
    content
      .font(Typography.callout)
      .dynamicTypeSize(...ViewerLayout.soundLargestText)
      .foregroundStyle(Colors.overlayText)
      .frame(width: ViewerLayout.soundButton, height: ViewerLayout.soundButton)
      .background(Colors.overlay, in: Circle())
      .padding(Self.reachRoom)
      .contentShape(Rectangle())
      .padding(-Self.reachRoom)
      .modifier(PointerLight(outline: .circle))
  }
}
