import SwiftUI

/// The introduction over what the window shows, while it has a page (``MobileIntroductionView``). What is under it
/// takes nothing, isn't read by VoiceOver, and offers the splash nowhere to land, as none of it can be seen. As it
/// goes, the home comes out from under it as it fades, and a Mac's picture is there at once, neither with anything of
/// its own still moving.
struct IntroductionPresenting: ViewModifier {
  let page: MobileIntroductionState?
  /// Whether a Mac's picture is what shows once it goes.
  let toPicture: Bool
  let send: (MainEvent) -> Void
  @Environment(\.splashLandings) private var landings

  func body(content: Content) -> some View {
    content
      .environment(\.splashLandings, isShown ? nil : landings)
      .disabled(isShown)
      .accessibilityHidden(while: isShown)
      .environment(\.isUnderIntroduction, isShown)
      // Else iPadOS slides the list of Macs in or away for half a second, though nothing here animates it.
      .transaction(value: isShown) { change in
        change.animation = nil
        change.disablesAnimations = true
      }
      .overlay {
        ZStack {
          if let page {
            MobileIntroductionView(state: page, send: send)
              .transition(AsymmetricTransition(insertion: IdentityTransition(), removal: OpacityTransition()))
          }
        }
        .animation(fade, value: isShown)
      }
      .onChange(of: isShown) { _, shows in
        if !shows {
          AccessibilityNotification.ScreenChanged()
            .post()
        }
      }
  }

  private var isShown: Bool {
    page != nil
  }

  private var fade: Animation? {
    toPicture ? nil : Motion.introductionFade
  }
}
