import SwiftUI

/// Setup: one page, no steps to click through. What is left to allow comes first, with the one button to click, and
/// moves down among what is on as macOS says so. On a screen too short for it all, the rows scroll and the line with
/// Done stays whole at the bottom.
public struct SetupView: View {
  let state: SetupState
  /// The most it is drawn: the room the screen gives the window.
  let most: CGFloat
  let send: (SettingsEvent) -> Void
  let choose: (SetupChoice) -> Void

  /// Creates Setup.
  ///
  /// - Parameters:
  ///   - state: What it draws.
  ///   - most: The most it is drawn: the room the screen gives the window.
  ///   - send: Receives what the person changes in its rows, as Settings' do.
  ///   - choose: Receives Later or Done.
  public init(
    state: SetupState,
    most: CGFloat,
    send: @escaping (SettingsEvent) -> Void,
    choose: @escaping (SetupChoice) -> Void
  ) {
    self.state = state
    self.most = most
    self.send = send
    self.choose = choose
  }

  /// The view's content.
  public var body: some View {
    FooterLayout(most: most) {
      ScrollView {
        rows
      }
      .scrollBounceBehavior(.basedOnSize)
      // Rows scrolled up fade out under the title bar rather than run into the window buttons. At rest nothing is
      // there: the hero starts below it. The system's own edge effect needs the title bar's safe area, which Setup
      // leaves out.
      .fadingEdges(top: WindowChrome.plainTitleBar)
      footer
    }
    .frame(width: SettingsLayout.setupWidth)
    .background(Colors.window)
    // Rows come, go and change in one soft step, as the window grows to them.
    .animation(Motion.strong(Motion.crossFade), value: state)
    .topOfWindow()
  }

  private var rows: some View {
    VStack(spacing: 0) {
      hero
      VStack(spacing: Spacing.xl) {
        if !state.steps.isEmpty {
          FormGroup(look: .card, rowsLead: .device, ground: Colors.accentSoft) {
            ForEach(state.steps) { step in
              SetupStepRow(step: step, send: send)
                .transition(.opacity)
            }
          }
          .transition(.opacity)
        }
        group(state.thisMacTitle) {
          SwitchRow(row: state.share, isDevice: true) { send(.share($0)) }
          if let problem = state.shareProblem {
            WarningRow(row: problem, underDevices: true, send: send)
              .transition(.opacity)
          }
          rows(state.allowed)
        }
        if !state.devices.isEmpty {
          group(state.devicesTitle) {
            rows(state.devices)
          }
        }
      }
      .padding(EdgeInsets(top: 0, leading: Spacing.xxl, bottom: Spacing.xxl, trailing: Spacing.xxl))
    }
  }

  private var hero: some View {
    VStack(spacing: 0) {
      AppIconArt(side: SettingsLayout.heroIcon)
        .padding(.bottom, Spacing.m)
      Text(state.title)
        .font(Typography.hero)
      Text(state.line)
        .font(Typography.body)
        .foregroundStyle(.secondary)
        .contentTransition(.opacity)
        .padding(.top, Spacing.xs)
    }
    .padding(
      EdgeInsets(top: SettingsLayout.heroTop, leading: Spacing.xxxl, bottom: Spacing.xxl, trailing: Spacing.xxxl)
    )
  }

  private func group(_ title: String, @ViewBuilder rows: () -> some View) -> some View {
    FormGroup(title: title, look: .card, titleLook: .page, rowsLead: .device) {
      rows()
    }
  }

  private func rows(_ rows: [SetupRowState]) -> some View {
    ForEach(rows) { row in
      SetupRow(row: row, send: send)
        .transition(.opacity)
    }
  }

  // Where the rest is chosen, with Later and Done, always whole at the bottom.
  private var footer: some View {
    VStack(spacing: 0) {
      Divider()
      HStack(spacing: Spacing.s) {
        Text(state.more)
          .font(Typography.small)
          .foregroundStyle(.secondary)
        Spacer()
        if let later = state.later {
          Button(later) { choose(.later) }
            .buttonStyle(.capsule(.plain, .large))
        }
        Button(state.done) { choose(.done) }
          .buttonStyle(.capsule(state.isReady ? .primary : .quiet, .large))
          .disabled(!state.isReady)
          .keyboardShortcut(state.isReady ? .defaultAction : nil)
      }
      .padding(.horizontal, Spacing.xxl)
      .padding(.vertical, Spacing.l)
    }
  }
}

#if DEBUG
  #Preview("One thing left") {
    SetupView(state: PreviewStates.setup, most: .infinity, send: { _ in }, choose: { _ in })
  }

  #Preview("Ready, dark") {
    SetupView(state: PreviewStates.setupReady, most: .infinity, send: { _ in }, choose: { _ in })
      .preferredColorScheme(.dark)
  }

  #Preview("As it first opens, on a short screen") {
    SetupView(state: PreviewStates.setupFirst, most: 500, send: { _ in }, choose: { _ in })
  }

  #Preview("Screen Recording asked for, dark") {
    SetupView(state: PreviewStates.setupReopen, most: .infinity, send: { _ in }, choose: { _ in })
      .preferredColorScheme(.dark)
  }

  #Preview("Sharing couldn't start") {
    SetupView(state: PreviewStates.setupCantListen, most: .infinity, send: { _ in }, choose: { _ in })
  }
#endif
