import SwiftUI

/// The introduction over what the window shows, while it has a page (``MobileIntroductionView``). What is under it
/// takes nothing, isn't read by VoiceOver, and offers the splash nowhere to land, as none of it can be seen. As it
/// goes, the home comes out from under it as it fades; a Mac's picture is there at once.
struct IntroductionPresenting: ViewModifier {
  let page: MobileIntroductionState?
  /// Whether a Mac's picture is what shows once it goes.
  let toPicture: Bool
  let send: (MainEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.splashLandings) private var landings

  func body(content: Content) -> some View {
    content
      .environment(\.splashLandings, isShown ? nil : landings)
      .disabled(isShown)
      .accessibilityHidden(isShown)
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
    guard !toPicture else {
      return nil
    }
    return reduceMotion ? Motion.reduced : Motion.introductionFade
  }
}
