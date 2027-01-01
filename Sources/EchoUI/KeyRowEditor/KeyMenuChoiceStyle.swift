import SwiftUI

/// How a choice of a key's menu in Customize Keys (``KeyMenuChoice``) is drawn, as in the system's menus: its words
/// alone across the menu, red where it takes something away, and lit while pressed.
struct KeyMenuChoiceStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(Typography.body)
      .foregroundStyle(configuration.role == .destructive ? Colors.destructiveInk : Colors.label)
      .padding(.horizontal, KeyRowLayout.editorMenuInset)
      .frame(
        minWidth: KeyRowLayout.editorMenu.width,
        maxWidth: .infinity,
        minHeight: KeyRowLayout.editorMenu.height,
        alignment: .leading
      )
      .background(configuration.isPressed ? Colors.fillPressed : .clear, in: Capsule())
      .contentShape(Rectangle())
      .padding(.horizontal, KeyRowLayout.editorMenuEdge)
  }
}

#if DEBUG
  #Preview("Two choices and one that takes the key away, light and dark") {
    LightAndDark {
      VStack(spacing: .zero) {
        Button("Move to Left") {}
        Button("Move to Favorites") {}
        Button("Remove", role: .destructive) {}
      }
      .buttonStyle(KeyMenuChoice())
      .padding()
      .background(Colors.listCard)
    }
  }
#endif
