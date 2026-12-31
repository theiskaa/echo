import SwiftUI

/// Tells where the words a person says stand on the pad (``TalkTouch``), as they come and as the pad moves; nothing
/// where the words are only a sample, with nobody to ask.
struct TalkTouched: ViewModifier {
  let talk: TalkState
  @Environment(\.talkTouch) private var touch

  func body(content: Content) -> some View {
    content
      .overlayPreferenceValue(Text.LayoutKey.self) { layouts in
        GeometryReader { view in
          Color.clear
            .onChange(of: LettersPlace(talk.said, layouts, in: view, .global), initial: true) { _, place in
              touch?.words = talk.hasWords ? place : nil
            }
        }
      }
      .onDisappear { touch?.words = nil }
  }
}
