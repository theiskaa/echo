import SwiftUI

/// The ring round the one chosen in a sidebar while more contrast is asked for
/// (``SwiftUI/View/chosenEdge(_:outline:)``).
struct ChosenEdge<Outline: InsettableShape>: ViewModifier {
  let isChosen: Bool
  let outline: Outline
  @Environment(\.colorSchemeContrast) private var contrast

  func body(content: Content) -> some View {
    content
      .overlay {
        if isChosen && contrast == .increased {
          outline
            .strokeBorder(.secondary, lineWidth: ControlLayout.hairline * 2)
            .allowsHitTesting(false)
        }
      }
  }
}
