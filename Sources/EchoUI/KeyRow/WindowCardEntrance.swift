import SwiftUI

/// How the card of the Mac's windows comes and goes: it tells what is in it whether the card stands
/// (``SwiftUI/EnvironmentValues/windowCardStands``), and each part of it moves by that, its windows between their
/// places in the Mac's picture and their tiles (``WindowFlight``). The card itself never moves.
struct WindowCardEntrance: Transition {
  func body(content: Content, phase: TransitionPhase) -> some View {
    content
      .environment(\.windowCardStands, phase.isIdentity)
  }
}
