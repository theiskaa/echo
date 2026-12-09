import SwiftUI

extension View {
  /// The face of a header control: interactive glass where the controls float on the Mac's card, and the neutral fill
  /// on iOS's bar, whose ground is the page's own (``ViewerLayout/controlsOnGlass``).
  ///
  /// - Parameter shape: The control's shape.
  /// - Returns: The control on its face.
  @ViewBuilder
  func controlFace<Face: Shape>(in shape: Face) -> some View {
    if ViewerLayout.controlsOnGlass {
      glassEffect(.regular.interactive(), in: shape)
    } else {
      background(Palette.fill, in: shape)
    }
  }
}
