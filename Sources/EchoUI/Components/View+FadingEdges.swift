import SwiftUI

extension View {
  /// Fades what scrolls past the view's top and foot over the heights given, rather than cutting it at a hard line.
  ///
  /// - Parameters:
  ///   - top: How tall the fade at its top is.
  ///   - foot: How tall the fade at its foot is.
  /// - Returns: The view, fading at its edges.
  func fadingEdges(top: CGFloat = 0, foot: CGFloat = 0) -> some View {
    mask {
      VStack(spacing: 0) {
        LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
          .frame(height: top)
        Color.black
        LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
          .frame(height: foot)
      }
    }
  }
}
