import SwiftUI

/// The Mac's Settings: this Mac and the sections in a sidebar, and beside it the chosen one's page, under Back, Forward
/// and its name on the window buttons' line. A page turns at once, with no motion; one taller than the window scrolls.
public struct SettingsView: View {
  let state: SettingsState
  let send: (SettingsEvent) -> Void

  /// Creates Settings.
  ///
  /// - Parameters:
  ///   - state: What it draws.
  ///   - send: Receives what the person does.
  public init(state: SettingsState, send: @escaping (SettingsEvent) -> Void) {
    self.state = state
    self.send = send
  }

  /// The view's content.
  public var body: some View {
    HStack(spacing: .zero) {
      SettingsSidebar(state: state.sidebar, send: send)
      VStack(spacing: .zero) {
        SettingsHeader(state: state.header, send: send)
        ScrollView {
          SettingsPageView(page: state.page, send: send)
            .padding(SettingsLayout.pageInset)
        }
        .scrollBounceBehavior(.basedOnSize)
        // What scrolls away fades under the title band, which has no edge of its own; at rest nothing stands there.
        .fadingEdges(top: SettingsLayout.pageInset.top)
        // Each section's page is its own, so one starts at its top and none keeps what was open on another.
        .id(state.sidebar.selected)
      }
      .background(Colors.settingsPage)
    }
    .ignoresSafeArea()
    .sheet(isPresented: pairCodeShown) {
      if let pairCode = state.pairCode {
        PairCodeSheet(state: pairCode, send: send)
      }
    }
  }

  // The sheet goes away only when the window says so: Esc and Close ask, and what they end is the window's to end.
  private var pairCodeShown: Binding<Bool> {
    Binding(get: { state.showsPairCode }, set: { if !$0 { send(.closePairCode) } })
  }
}

#if DEBUG
  @MainActor private func settingsSections() -> some View {
    ScrollView {
      VStack(spacing: Spacing.l) {
        ForEach(PreviewStates.settingsSections, id: \.name) { sample in
          SettingsView(state: sample.state) { _ in }
            .frame(width: SettingsLayout.window.width, height: SettingsLayout.window.height)
        }
      }
    }
    .frame(height: SettingsLayout.window.height)
  }

  #Preview("Every section") {
    settingsSections()
  }

  #Preview("Every section, dark") {
    settingsSections()
      .preferredColorScheme(.dark)
  }
#endif
