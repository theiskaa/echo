import SwiftUI

/// A page as wide as the window coming in front as it stands, with none of it still changing from the page before; and
/// what changes on it behind the home changing at once: a page out of its window plays nothing, so what moved there
/// would move only as the page comes again. Beside the list a page moves as it likes.
struct PageStandsStill: ViewModifier {
  /// Whether the window is one column wide.
  let oneColumn: Bool
  /// Whether the home or the page is in front.
  let front: MobileFront

  func body(content: Content) -> some View {
    content
      .transaction(value: oneColumn ? front : nil) { still(&$0) }
      .transaction { change in
        if oneColumn, front == .list {
          still(&change)
        }
      }
  }

  private func still(_ change: inout Transaction) {
    change.animation = nil
    change.disablesAnimations = true
  }
}
