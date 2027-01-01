import SwiftUI

/// A choice of a key's menu in Customize Keys (``KeyMenu``), which closes the menu as it is chosen.
struct KeyMenuChoice: PrimitiveButtonStyle {
  @Environment(\.dismiss) private var dismiss

  func makeBody(configuration: Configuration) -> some View {
    Button(role: configuration.role) {
      dismiss()
      configuration.trigger()
    } label: {
      configuration.label
    }
    .buttonStyle(KeyMenuChoiceStyle())
  }
}
