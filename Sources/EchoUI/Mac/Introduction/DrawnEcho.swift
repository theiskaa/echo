import SwiftUI

/// Echo's window on this Mac's drawn desktop, with another Mac's screen in it.
struct DrawnEcho: View {
  /// The size of the screen it is on, which it is drawn by.
  let screen: CGSize

  var body: some View {
    DrawnDesktop.there
      .clipShape(RoundedRectangle(cornerRadius: inset, style: .continuous))
      .padding(.top, screen.height * DrawnLayout.echoBand)
      .padding([.horizontal, .bottom], inset)
      .frame(width: screen.width * DrawnLayout.echo.width, height: screen.height * DrawnLayout.echo.height)
      .background(Colors.card)
      .clipShape(RoundedRectangle(cornerRadius: screen.width * DrawnLayout.windowCorner, style: .continuous))
      // Clear of the dock, as a window is.
      .padding(.bottom, screen.width * (DrawnLayout.dock.height + DrawnLayout.dockFoot * 2))
      .padding(.top, screen.width * DrawnLayout.menuBar)
  }

  private var inset: CGFloat {
    screen.width * DrawnLayout.echoInset
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      DrawnEcho(screen: PreviewStates.drawnScreen)
        .padding()
        .background(Colors.plate)
    }
  }
#endif
