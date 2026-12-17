import SwiftUI

/// The command palette as a Mac shows it: in a clear window laid over the main window, the panel hung near its top,
/// coming and going as on an iPad. A click anywhere in the window but the panel closes it, so it never reaches what is
/// under it.
public struct PaletteOverlay: View {
  let state: PaletteState?
  let send: (PaletteEvent) -> Void

  /// Creates the overlay.
  ///
  /// - Parameters:
  ///   - state: The palette while it is open; nil while it is closed or leaving.
  ///   - send: Receives what the person does, and when the panel came on screen and finished leaving it.
  public init(state: PaletteState?, send: @escaping (PaletteEvent) -> Void) {
    self.state = state
    self.send = send
  }

  /// The view's content.
  public var body: some View {
    Color.clear
      .modifier(PalettePresenting(state: state, send: send))
  }
}

#if DEBUG
  #Preview("Over the main window, watching") {
    LightAndDark {
      PaletteOverlay(state: PreviewStates.paletteWatchingTyping) { _ in }
        .frame(width: 900, height: 600)
    }
  }
#endif
