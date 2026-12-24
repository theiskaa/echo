import EchoFront
import EchoUI
import SwiftUI

/// Gives the menu bar the window's items, and answers in the window itself the one key of theirs an item can't show:
/// ⌘=, which zooms in as ⌘+ does, since + is typed with Shift on most keyboards and an item has one key. It is a button
/// behind the window's content, so it answers whatever has the keys, as with the list over the picture or on a Mac that
/// can only be watched, and it applies as Zoom In does. It draws nothing and takes no touch.
struct WindowMenu: ViewModifier {
  let menu: MobileMenu

  func body(content: Content) -> some View {
    content
      .focusedSceneValue(\.mobileMenu, menu)
      .background {
        Button(MobileWords.zoomIn) { menu.send(.zoom(in: true)) }
          .keyboardShortcut(menu.state.showsKeys ? KeyboardShortcut(MenuKeys.zoomInEqual) : nil)
          .disabled(!menu.state.scaleOn)
          .opacity(0)
          .allowsHitTesting(false)
          .accessibilityHidden(true)
      }
  }
}
