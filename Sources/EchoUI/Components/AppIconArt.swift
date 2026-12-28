import SwiftUI

/// The app icon: Echo in ink on a white tile, drawn at any size so the icon files and Settings' General page share it.
public struct AppIconArt: View {
  let side: CGFloat
  let square: Bool

  /// Creates the art.
  ///
  /// - Parameters:
  ///   - side: The tile's side in points.
  ///   - square: Whether the ground fills the square to its edges with no edge line, for iOS, which cuts the shape
  ///     itself.
  public init(side: CGFloat, square: Bool = false) {
    self.side = side
    self.square = square
  }

  /// The tile and the mark.
  public var body: some View {
    ZStack {
      RoundedRectangle(cornerRadius: corner, style: .continuous)
        .fill(
          LinearGradient(
            colors: [AppIconLayout.tileTop, AppIconLayout.tileBottom],
            startPoint: .top,
            endPoint: .bottom
          )
        )
        .overlay(
          RoundedRectangle(cornerRadius: corner, style: .continuous)
            .strokeBorder(
              edge,
              lineWidth: max(side * AppIconLayout.edgeShare, AppIconLayout.thinnestEdge)
            )
        )
      EchoMark(active: false)
        .foregroundStyle(AppIconLayout.ink)
    }
    .frame(width: side, height: side)
  }

  private var corner: CGFloat {
    square ? 0 : side * AppIconLayout.cornerShare
  }

  private var edge: Color {
    square ? .clear : AppIconLayout.tileEdge
  }
}

#if DEBUG
  #Preview("Icon") {
    AppIconArt(side: 128)
      .padding()
  }
#endif
