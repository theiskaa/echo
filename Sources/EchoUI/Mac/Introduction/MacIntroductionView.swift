import SwiftUI

/// The introduction on the Mac, over the whole main window until it is over: the page every device has
/// (``IntroductionPage``), with the Mac's own middles.
struct MacIntroductionView: View {
  let state: MacIntroductionState
  let send: (MainEvent) -> Void
  @Environment(\.splashLandings) private var landings
  // When the page last changed, or the splash over it ended.
  @State private var settled = ContinuousClock.now

  var body: some View {
    IntroductionPage(
      frame: state.frame,
      steps: Self.steps,
      isPairing: state.isPairing,
      hasOpened: landings.haveOpened,
      send: send
    ) { middle in
      content(in: middle)
    } problem: {
      if let problem = state.problem {
        FormGroup(look: .card) {
          WarningRow(row: problem, send: settings)
        }
      }
    }
    .onChange(of: Page(step: state.frame.step, isPairing: state.isPairing, hasOpened: landings.haveOpened)) {
      settled = .now
    }
    .onChange(of: News(step: state.frame.step, lines: state.news)) { old, new in
      announce(new, after: old)
    }
  }

  @ViewBuilder private func content(in middle: IntroductionMiddle) -> some View {
    switch state.body {
    case .nothing:
      EmptyView()
    case .uses(let shares, let isEnabled, let share, let see):
      UsePage(
        shares: shares,
        isEnabled: isEnabled,
        share: share,
        see: see,
        question: state.frame.title,
        middle: middle
      ) {
        press(.introduction(.share($0)))
      }
    case .permissions(let rows, let next, let showsPointer, let showsScreen):
      PermissionsPage(
        rows: rows,
        next: next,
        showsPointer: showsPointer,
        showsScreen: showsScreen,
        middle: middle,
        send: settings
      )
    case .devices(let devices):
      DevicesPage(devices: devices, middle: middle, send: press)
    case .pairing(let message):
      IntroductionPairing(message: message, middle: middle, send: send)
    }
  }

  private func settings(_ event: SettingsEvent) {
    press(.introduction(.settings(event)))
  }

  // The second press of a double one lands on whatever came under it, so a page just come takes none, in its middle as
  // at its foot.
  private func press(_ event: MainEvent) {
    guard landings.haveOpened, settled.duration(to: .now) > ViewerLayout.footSettles else {
      return
    }
    send(event)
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

  private static let steps = [IntroductionStep.welcome, .use, .allow, .add]

  private struct Page: Equatable {
    let step: IntroductionStep
    let isPairing: Bool
    let hasOpened: Bool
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

  #Preview("Every page, 860 × 608") {
    MacIntroductionSample(room: PreviewStates.introductionRooms[2])
  }
#endif
