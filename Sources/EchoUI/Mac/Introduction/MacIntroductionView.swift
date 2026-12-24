import SwiftUI

/// The introduction on the Mac, over the whole main window until it is over: the page every device has
/// (``IntroductionPage``), with the Mac's own middles.
struct MacIntroductionView: View {
  let state: MacIntroductionState
  let send: (MainEvent) -> Void
  @Environment(\.splashLandings) private var landings
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    IntroductionPage(
      frame: state.frame,
      isPairing: state.isPairing,
      rows: state.rows,
      hasOpened: landings.haveOpened,
      send: send
    ) { middle, press in
      content(in: middle, press: press)
    } problem: { press in
      if !state.problemLeads {
        problem(look: .regular, press: press)
      }
    }
    // What is under something that grows or shrinks in the middle goes with it.
    .animation(Motion.introductionMove(still: reduceMotion), value: state)
    .onChange(of: News(step: state.frame.step, lines: state.news)) { old, new in
      announce(new, after: old)
    }
  }

  @ViewBuilder private func content(
    in middle: IntroductionMiddle,
    press: @escaping (MainEvent) -> Void
  ) -> some View {
    switch state.body {
    case .nothing:
      EmptyView()
    case .uses(let shares, let isEnabled, let share, let see):
      UsePage(
        shares: shares,
        isEnabled: isEnabled,
        share: share,
        see: see,
        question: state.frame.title
      ) {
        press(.introduction(.share($0)))
      }
    case .permissions(let permissions):
      PermissionsPage(permissions: permissions) { press(.introduction(.settings($0))) }
    case .devices(let devices):
      VStack(spacing: IntroductionLayout.groupGap) {
        problem(look: .compact, press: press)
          .transition(Motion.introductionRise(still: reduceMotion))
        DevicesPage(devices: devices, send: press)
      }
    case .pairing(let message):
      IntroductionPairing(message: message, middle: middle, send: press)
    }
  }

  // A card of one row, as large as the rows it stands by.
  @ViewBuilder private func problem(
    look: IntroductionRowLook,
    press: @escaping (MainEvent) -> Void
  ) -> some View {
    if let problem = state.problem {
      IntroductionList {
        IntroductionRow(
          symbol: "exclamationmark.triangle.fill",
          tile: .warning,
          title: problem.title,
          detail: problem.detail,
          look: look
        ) {
          if let action = problem.action {
            RowButton(title: action.title) { press(.introduction(.settings(action.event))) }
              .transition(Motion.introductionSwap)
          }
        }
      }
    }
  }

  // What came into the page the person is on is said, as nothing else tells VoiceOver; a new page says its title.
  private func announce(_ new: News, after old: News) {
    guard new.step == old.step else {
      return
    }
    for line in new.lines where !old.lines.contains(line) {
      AccessibilityNotification.Announcement(line)
        .post()
    }
  }

  private struct News: Equatable {
    let step: IntroductionStep
    let lines: [String]
  }
}

#if DEBUG
  #Preview("Every page, 480 × 360") {
    MacIntroductionSample(room: PreviewStates.introductionRooms[0])
  }

  #Preview("Every page, 700 × 570") {
    MacIntroductionSample(room: PreviewStates.introductionRooms[1])
  }

  #Preview("Every page, 1120 × 728") {
    MacIntroductionSample(room: PreviewStates.introductionRooms[2])
  }
#endif
