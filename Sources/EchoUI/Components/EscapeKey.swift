import SwiftUI

/// What Esc on a keyboard presses in a sheet or a popover on iOS: a button set behind what shows there, so the key
/// reaches it whatever is in front. It draws nothing and takes no touch. iPadOS gives ⌘. as Esc, so that presses it
/// too.
struct EscapeKey: View {
  let title: String
  var isOn = true
  let action: () -> Void

  var body: some View {
    Button(title, action: action)
      .keyboardShortcut(isOn ? .cancelAction : nil)
      .opacity(0)
      .allowsHitTesting(false)
      .accessibilityHidden(true)
  }
}

#if DEBUG
  #Preview("Behind a sheet's title, where it draws nothing") {
    Text(PreviewStates.gestures.title)
      .padding()
      .background {
        EscapeKey(title: PreviewStates.gestures.close) {}
      }
  }
#endif
