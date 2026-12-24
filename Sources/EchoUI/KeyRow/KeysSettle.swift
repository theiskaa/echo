import SwiftUI

/// The place Take Control and the keys share, where the keys take no touch for a moment once they come in the button's
/// place (``KeyRowLayout/settle``), so the second tap of a quick two on the button presses none. Nothing of them shows
/// it, and VoiceOver presses them at once.
struct KeysSettle: ViewModifier {
  /// Whether the button stands there, as the person watches.
  let watching: Bool
  /// The moment.
  var wait = Wait.keysSettle()
  @State private var settles = false

  func body(content: Content) -> some View {
    content
      .environment(\.keysSettle, settles)
      .onChange(of: watching) { _, watching in
        settles = !watching
      }
      .task(id: settles) {
        if settles, await wait.lasts() {
          settles = false
        }
      }
  }
}
