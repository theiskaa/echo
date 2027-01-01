import SwiftUI

/// Keeps the status bar as the page under a sheet has it, set on what each sheet shows: a sheet asks the system for its
/// own, and the clock came back over the Mac's picture beside one.
struct StatusBarAsUnder: ViewModifier {
  @Environment(\.hidesStatusBar) private var hides

  func body(content: Content) -> some View {
    #if os(iOS)
      content
        .statusBarHidden(hides)
    #else
      content
    #endif
  }
}
