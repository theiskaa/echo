import SwiftUI

/// A page moving as something on it changes (``SwiftUI/View/pageMotion(_:)``).
struct PageMotion<Value: Equatable>: ViewModifier {
  let value: Value
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    content
      .animation(reduceMotion ? nil : Motion.strong(Motion.crossFade), value: value)
  }
}
