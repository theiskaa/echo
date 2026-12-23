import SwiftUI

/// This Mac beside the permissions, drawn: its screen under a veil until Echo may see it, and a pointer on it once Echo
/// may move one.
struct DrawnMac: View {
  let width: CGFloat
  let showsPointer: Bool
  let showsScreen: Bool
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    DrawnDevice(look: .mac, width: width) {
      DrawnDesktop.here
        .overlay {
          Colors.veil
            .opacity(showsScreen ? 0 : 1)
            .animation(reduceMotion ? Motion.reduced : Motion.drawnVeil, value: showsScreen)
        }
        .overlay {
          GeometryReader { screen in
            pointer
              .position(
                x: screen.size.width * DrawnLayout.pointerAt.x,
                y: screen.size.height * DrawnLayout.pointerAt.y
              )
          }
        }
    }
  }

  private var pointer: some View {
    Image(systemName: "cursorarrow")
      .font(.system(size: DrawnLayout.pointer))
      .foregroundStyle(Colors.pointer)
      // Twice, as one shadow is too faint to be an edge.
      .shadow(color: Colors.pointerEdge, radius: DrawnLayout.pointerEdge)
      .shadow(color: Colors.pointerEdge, radius: DrawnLayout.pointerEdge)
      .offset(showsPointer || reduceMotion ? .zero : DrawnLayout.pointerFrom)
      .opacity(showsPointer ? 1 : 0)
      .animation(reduceMotion ? Motion.reduced : Motion.drawnPointer, value: showsPointer)
  }
}

#if DEBUG
  #Preview("With nothing allowed, then Accessibility, then both, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        DrawnMac(width: IntroductionLayout.allowedMac, showsPointer: false, showsScreen: false)
        DrawnMac(width: IntroductionLayout.allowedMac, showsPointer: true, showsScreen: false)
        DrawnMac(width: IntroductionLayout.allowedMac, showsPointer: true, showsScreen: true)
      }
      .padding()
      .background(Colors.plate)
    }
  }
#endif
