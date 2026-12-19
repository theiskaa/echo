import SwiftUI

/// A button in a group's look (``FormLook/pushesButtons``): macOS's own push button in the Mac's Settings, prominent in
/// the accent where its kind is the one thing to do; elsewhere Echo's small capsule of its kind.
struct FormButton: ViewModifier {
  let kind: CapsuleButtonStyle.Kind
  @Environment(\.formLook) private var look

  @ViewBuilder
  func body(content: Content) -> some View {
    if !look.pushesButtons {
      content
        .buttonStyle(.capsule(kind, .small))
    } else if kind == .primary || kind == .quietDefault {
      content
        .buttonStyle(.borderedProminent)
    } else {
      content
        .buttonStyle(.bordered)
    }
  }
}
