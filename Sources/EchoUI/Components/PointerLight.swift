import SwiftUI

/// Lights a control under an iPad's trackpad or mouse pointer, as the system lights its own buttons, in the control's
/// shape and only while it can be used; nothing on the Mac.
struct PointerLight<Outline: Shape>: ViewModifier {
  let outline: Outline
  @Environment(\.isEnabled) private var isEnabled

  func body(content: Content) -> some View {
    #if os(iOS)
      content
        .contentShape(.hoverEffect, outline)
        .hoverEffect(.highlight, isEnabled: isEnabled)
    #else
      content
    #endif
  }
}
