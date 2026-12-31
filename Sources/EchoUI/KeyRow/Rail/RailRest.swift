import SwiftUI

/// The rails beside a sideways picture going quiet once no key or button on them is used for a while
/// (``RailLayout/restsAfter``), so the picture leads: faded, never gone, and every key and button on them works at the
/// first touch, which brings them back; the menu brings them back once something in it is chosen. They stay up where
/// they may not rest (``RailLayout/mayRest(keys:held:)``), and under Increase Contrast and VoiceOver.
struct RailRest: ViewModifier {
  /// Whether the person controls the Mac, as only then they rest.
  let controls: Bool
  /// The keys on them; nil while there are none.
  let keys: KeyRowState?
  /// The keys held and what was used, read here alone.
  let use: RailUse
  /// The while.
  var wait = Wait.railRest()
  @State private var rests = false
  @Environment(\.colorSchemeContrast) private var contrast
  @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

  func body(content: Content) -> some View {
    content
      .opacity(rests ? RailLayout.restingInk : 1)
      .animation(rests ? Motion.railRest : Motion.strong(Motion.crossFade), value: rests)
      .task(id: Turn(may: may, uses: use.uses)) {
        rests = false
        if may, await wait.lasts() {
          rests = true
        }
      }
  }

  // Whether they may rest now. A key held or let go changes it, which starts the wait anew.
  private var may: Bool {
    controls && RailLayout.mayRest(keys: keys, held: !use.held.isEmpty) && contrast != .increased && !voiceOver
  }

  // What starts the wait anew.
  private struct Turn: Equatable {
    let may: Bool
    let uses: Int
  }
}
