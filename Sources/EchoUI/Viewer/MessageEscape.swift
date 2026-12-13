import SwiftUI

/// Esc sends what a viewer message says it does, from anywhere on what it is drawn on, as closing an ended visit: no
/// button takes it, as Close is sometimes the default. What it is drawn on takes focus while Esc does something.
struct MessageEscape: ViewModifier {
  /// What Esc sends; nil while it does nothing.
  let escape: ViewerEvent?
  let send: (ViewerEvent) -> Void
  @FocusState private var focused: Bool

  func body(content: Content) -> some View {
    content
      .focusable(escape != nil)
      .focused($focused)
      .focusEffectDisabled()
      .onKeyPress(.escape) {
        guard let escape else {
          return .ignored
        }
        send(escape)
        return .handled
      }
      .onChange(of: escape, initial: true) {
        focused = escape != nil
      }
  }
}
