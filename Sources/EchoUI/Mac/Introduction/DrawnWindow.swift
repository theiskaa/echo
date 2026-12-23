import SwiftUI

/// A window on a drawn desktop: a sidebar and a few lines.
struct DrawnWindow: View {
  /// The size of the screen it is on, which it is drawn by.
  let screen: CGSize

  var body: some View {
    HStack(spacing: 0) {
      Colors.plate
        .frame(width: width * DrawnLayout.windowSide)
      VStack(alignment: .leading, spacing: screen.height * DrawnLayout.windowLineGap) {
        ForEach(DrawnLayout.windowLines, id: \.self) { length in
          Capsule()
            .fill(Colors.fillPressed)
            .frame(width: width * length, height: screen.height * DrawnLayout.windowLine)
        }
      }
      .padding(width * DrawnLayout.windowInset)
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
    .frame(width: width, height: screen.height * DrawnLayout.window.height)
    .background(Colors.card)
    .clipShape(RoundedRectangle(cornerRadius: screen.width * DrawnLayout.windowCorner, style: .continuous))
  }

  private var width: CGFloat {
    screen.width * DrawnLayout.window.width
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      DrawnWindow(screen: PreviewStates.drawnScreen)
        .padding()
        .background(Colors.plate)
    }
  }
#endif
