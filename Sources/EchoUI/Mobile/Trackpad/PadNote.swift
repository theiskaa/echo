import SwiftUI

/// What the trackpad says at its top while the drag lock holds the Mac's button down with no finger on the pad:
/// "Dragging · Tap to drop", in the accent the pad's held light takes, so the person knows the button is down with
/// haptics off and the light gone. It takes no touch: the pad under it does.
struct PadNote: View {
  let words: String
  /// Whether it stands on the picture, where the picture is the pad: solid and dark there, as the picture's other
  /// notes.
  var onPicture = false

  var body: some View {
    Label(words, systemImage: Self.symbol)
      .font(Typography.small)
      .foregroundStyle(onPicture ? AnyShapeStyle(Colors.overlayText) : AnyShapeStyle(.tint))
      .lineLimit(1)
      .minimumScaleFactor(Typography.oneLineLeastScale)
      .padding(.horizontal, MainLayout.hintPadding)
      .frame(height: MainLayout.hintHeight)
      .background(ground, in: .capsule)
      .allowsHitTesting(false)
      .accessibilityAddTraits(.updatesFrequently)
  }

  private var ground: AnyShapeStyle {
    onPicture ? AnyShapeStyle(Colors.overlay) : AnyShapeStyle(.tint.opacity(Colors.heldFill))
  }

  // A finger pressing, as the held button.
  private static let symbol = "hand.point.up.left.fill"
}

#if DEBUG
  #Preview("On a phone's pad, light and dark") {
    LightAndDark {
      TrackpadSurface()
        .overlay(alignment: .top) {
          VStack(spacing: Spacing.s) {
            PadNote(words: "Dragging · Tap to drop")
            PadNote(words: "Dragging · Tap to drop", onPicture: true)
          }
          .padding(.top, TouchLayout.padNoteInset)
        }
        .frame(width: PreviewStates.phoneWidth, height: TouchLayout.deck * 2)
        .padding()
        .background(Colors.page)
    }
  }
#endif
