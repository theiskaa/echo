import SwiftUI

/// The introduction on iOS, over the whole window: what Echo does, what to do on the Mac first, then finding that Mac,
/// and pairing it on the page it began on (``MobileIntroductionState``). Each page is laid out by the room it has, so
/// an iPhone, an iPad and an iPhone Duo folding or opening are one view.
struct MobileIntroductionView: View {
  let state: MobileIntroductionState
  let send: (MainEvent) -> Void
  @Environment(\.splashLandings) private var landings
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    IntroductionPage(
      frame: state.frame,
      steps: Self.steps,
      isPairing: state.isPairing,
      inHalves: state.inHalves,
      rows: state.rows,
      hasOpened: landings.haveOpened,
      send: send
    ) { middle, press in
      switch state.body {
      case .onMac(let steps, let menu, let get):
        OnMacPage(steps: steps, menu: menu, get: get, middle: middle)
      case .pairing(let message):
        IntroductionPairing(message: message, middle: middle, send: press)
      case .nothing, .found, .noneYet:
        FindingPage(shown: state.body, send: press)
      }
    }
    // What is under something that grows or shrinks in the middle goes with it.
    .animation(Motion.introductionMove(still: reduceMotion), value: state)
    // A sheet's keyboard, as in the one that scans a code, moves nothing under the sheet.
    .ignoresSafeArea(.keyboard)
  }

  // Every page there is, which says only from which side one comes.
  private static let steps: [IntroductionStep] = [.welcome, .onMac, .find]
}

#if DEBUG
  #Preview("iPhone, 402 × 874") {
    MobileIntroductionSample(room: PreviewStates.introductionRooms[3])
  }

  #Preview("iPhone on its side, 874 × 402") {
    MobileIntroductionSample(room: PreviewStates.introductionRooms[4])
  }

  #Preview("iPad, 1180 × 820") {
    MobileIntroductionSample(room: PreviewStates.introductionRooms[5])
  }

  #Preview("iPhone Duo's cover, 466 × 678") {
    MobileIntroductionSample(room: PreviewStates.introductionRooms[6])
  }

  #Preview("iPhone Duo inside, 951 × 669") {
    MobileIntroductionSample(room: PreviewStates.introductionRooms[7])
  }
#endif
