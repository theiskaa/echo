import SwiftUI

/// Stands what it is put on at the bottom right corner of what shows of the picture, over what covers that foot: where
/// the window's state stands the picture, or while a zoom moves where the stage shows its corner at each refresh
/// (``LivePinch/corner``), so it stays there all the way.
struct PictureCorner: ViewModifier {
  /// That corner at rest, in the picture's room.
  let corner: CGPoint
  /// The top of what covers the room's foot, which it stays over.
  let cover: CGFloat
  @Environment(\.livePinch) private var pinch

  func body(content: Content) -> some View {
    content.modifier(Step(animatableData: cover, corner: corner, live: pinch?.corner))
  }

  // The cover part of the way to where it goes, as the window moves it: apart from the corner, which the stage moves
  // meanwhile.
  private struct Step: ViewModifier, Animatable {
    var animatableData: CGFloat
    let corner: CGPoint
    let live: CGPoint?

    func body(content: Content) -> some View {
      content
        .modifier(Place(corner: corner, cover: animatableData, live: live))
        // As a zoom comes to rest the picture is there already: where it stands then is no move from where it stood.
        .transaction(value: live) { $0.animation = nil }
    }
  }

  // The stage's own corner is where it is at each refresh, never on the way there.
  private struct Place: GeometryEffect {
    var corner: CGPoint
    let cover: CGFloat
    let live: CGPoint?

    var animatableData: CGPoint.AnimatableData {
      get { corner.animatableData }
      set { corner.animatableData = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
      let stands = live ?? corner
      return ProjectionTransform(
        CGAffineTransform(translationX: stands.x - size.width, y: min(stands.y, cover) - size.height)
      )
    }
  }
}

#if DEBUG
  #Preview("On the picture's corner, and over what covers its foot") {
    let chrome = PreviewStates.mobileFilesOnPad.chrome
    let side = PreviewStates.phoneWidth
    HStack(spacing: Spacing.l) {
      ForEach([side, side / 2], id: \.self) { cover in
        FullScreenButton(name: chrome.fullScreen, symbol: chrome.fullScreenSymbol) {}
          .padding(ViewerLayout.soundInset)
          .modifier(PictureCorner(corner: CGPoint(x: side, y: side), cover: cover))
          .frame(width: side, height: side, alignment: .topLeading)
          .sampleOver(PreviewStates.wallpaper)
      }
    }
  }
#endif
