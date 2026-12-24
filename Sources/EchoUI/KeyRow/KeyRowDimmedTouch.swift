import SwiftUI

/// Tells of a finger landing on the keys row's cards while their keys are dimmed, when none of the keys hears it: by
/// way of the device's watch of every finger (``KeyRowPressFeed``), so with none, as on a Mac, it hears nothing.
struct KeyRowDimmedTouch: ViewModifier {
  let send: (KeyRowEvent) -> Void
  @Environment(\.keyRowPressFeed) private var feed
  @Environment(\.keysHome) private var home
  @Environment(\.isEnabled) private var isEnabled
  @State private var id = UUID()
  // Where the cards stand, in the window.
  @State private var frame: CGRect?

  func body(content: Content) -> some View {
    content
      .onGeometryChange(for: CGRect.self) { proxy in
        proxy.frame(in: .global)
      } action: { frame in
        self.frame = frame
        update()
      }
      .onChange(of: isEnabled) {
        update()
      }
      .onDisappear { feed?.hide(id) }
  }

  private func update() {
    guard !isEnabled, let frame else {
      feed?.hide(id)
      return
    }
    feed?.show(id, in: home, at: frame, takesBack: false) { change in
      if case .landed = change {
        send(.touchedDimmed)
      }
    }
  }
}
