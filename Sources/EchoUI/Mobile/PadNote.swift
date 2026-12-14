import SwiftUI

/// What the trackpad says at its top while the drag lock holds the Mac's button down with no finger on the pad:
/// "Dragging · Tap to drop", in the accent the pad's held light takes, so the person knows the button is down with
/// haptics off and the light gone. It takes no touch: the pad under it does.
struct PadNote: View {
  let words: String

  var body: some View {
    Label(words, systemImage: Self.symbol)
      .font(Typography.small)
      .foregroundStyle(.tint)
      .lineLimit(1)
      .minimumScaleFactor(Typography.oneLineLeastScale)
      .padding(.horizontal, MainLayout.hintPadding)
      .frame(height: MainLayout.hintHeight)
      .background(.tint.opacity(Palette.heldFill), in: .capsule)
      .allowsHitTesting(false)
      .accessibilityAddTraits(.updatesFrequently)
  }

  // A finger pressing, as the held button.
  private static let symbol = "hand.point.up.left.fill"
}

#if DEBUG
  #Preview("On a phone's pad, light and dark") {
    LightAndDark {
      TrackpadSurface(presses: 0)
        .overlay(alignment: .top) {
          PadNote(words: "Dragging · Tap to drop")
            .padding(.top, TouchLayout.padNoteInset)
        }
        .frame(width: PreviewStates.phoneWidth, height: TouchLayout.deck * 2)
        .padding()
        .background(Palette.page)
    }
  }
#endif
