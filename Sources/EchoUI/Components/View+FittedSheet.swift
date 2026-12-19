import SwiftUI

extension View {
  /// Stands the sheet this view fills exactly as tall as its content, with the grabber over it, so nothing empty
  /// stands under its last line and the window behind is never pushed back as a full sheet's is. Until the content has
  /// been measured, half the screen. Where the content is taller than the screen, the system stops the sheet at its
  /// top and the content scrolls. Only a sheet on iOS has a height to fit; elsewhere, as in a popover, it does nothing.
  ///
  /// - Parameter height: The content's height, as it last laid out; zero before it has.
  /// - Returns: The view, its sheet fitted to it.
  func fittedSheet(height: CGFloat) -> some View {
    #if os(iOS)
      presentationDetents(height > .zero ? [.height(height)] : [.medium])
        .presentationDragIndicator(.visible)
    #else
      self
    #endif
  }
}
