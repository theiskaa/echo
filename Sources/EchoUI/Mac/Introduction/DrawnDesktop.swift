import SwiftUI

/// A Mac's desktop drawn with plain shapes: its wallpaper, its menu bar and its dock, and what is in front.
struct DrawnDesktop<Front: View>: View {
  /// Its wallpaper, which says whose it is.
  let wallpaper: [Color]
  /// What is in front, given the size of the screen.
  @ViewBuilder let front: (CGSize) -> Front

  var body: some View {
    GeometryReader { screen in
      ZStack {
        LinearGradient(colors: wallpaper, startPoint: .topLeading, endPoint: .bottomTrailing)
        front(screen.size)
      }
      .overlay(alignment: .top) {
        Color.white
          .opacity(DrawnLayout.barOpacity)
          .frame(height: screen.size.width * DrawnLayout.menuBar)
      }
      .overlay(alignment: .bottom) {
        dock(across: screen.size.width)
          .padding(.bottom, screen.size.width * DrawnLayout.dockFoot)
      }
    }
  }

  private func dock(across width: CGFloat) -> some View {
    HStack(spacing: width * DrawnLayout.dockInset) {
      ForEach(0..<DrawnLayout.dockApps, id: \.self) { _ in
        RoundedRectangle(cornerRadius: width * DrawnLayout.dockInset, style: .continuous)
          .fill(.white.opacity(DrawnLayout.dockAppOpacity))
      }
    }
    .padding(width * DrawnLayout.dockInset)
    .frame(width: width * DrawnLayout.dock.width, height: width * DrawnLayout.dock.height)
    .background(
      .white.opacity(DrawnLayout.barOpacity),
      in: RoundedRectangle(cornerRadius: width * DrawnLayout.dockCorner, style: .continuous)
    )
  }
}

extension DrawnDesktop where Front == DrawnWindow {
  /// This Mac's desktop, with a window of its own in front.
  static var here: DrawnDesktop {
    DrawnDesktop(wallpaper: Colors.drawnHere) { DrawnWindow(screen: $0) }
  }

  /// Another Mac's.
  static var there: DrawnDesktop {
    DrawnDesktop(wallpaper: Colors.drawnThere) { DrawnWindow(screen: $0) }
  }
}

extension DrawnDesktop where Front == DrawnEcho {
  /// This Mac's, with Echo in front on another Mac's screen.
  static var seeing: DrawnDesktop {
    DrawnDesktop(wallpaper: Colors.drawnHere) { DrawnEcho(screen: $0) }
  }
}

#if DEBUG
  #Preview("This Mac's, another's, and that one's in Echo on this Mac") {
    HStack {
      DrawnDevice(look: .mac, width: IntroductionLayout.allowedMac) { DrawnDesktop.here }
      DrawnDevice(look: .mac, width: IntroductionLayout.allowedMac) { DrawnDesktop.there }
      DrawnDevice(look: .mac, width: IntroductionLayout.allowedMac) { DrawnDesktop.seeing }
    }
    .padding()
  }
#endif
