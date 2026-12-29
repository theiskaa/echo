import SwiftUI

/// The place the keys share with Take Control and with the buttons that end a talk (``TalkKeys``), where the keys take
/// no touch for a moment once they come in a button's place (``KeyRowLayout/settle``), so the second tap of a quick two
/// on the button presses none. Nothing of them shows it, and VoiceOver presses them at once.
struct KeysSettle: ViewModifier {
  /// Whether the person watches, with Take Control there.
  let watching: Bool
  /// Whether the person talks to type, with a talk's buttons there.
  var talks = false
  /// The moment.
  var wait = Wait.keysSettle()
  @State private var settles = false

  func body(content: Content) -> some View {
    content
      .environment(\.keysSettle, settles)
      .onChange(of: buttons) { _, buttons in
        settles = !buttons
      }
      .task(id: settles) {
        if settles, await wait.lasts() {
          settles = false
        }
      }
  }

  // Whether buttons to tap stand there.
  private var buttons: Bool {
    watching || talks
  }
}
