import SwiftUI

/// Settings, in the main window's own parts on one ground: the sections in a sidebar that folds away with the toggle
/// beside the window buttons, and the chosen section's page beside it with no card of its own, its groups standing off
/// the ground, under the title band's section name. A section turns at once, with no motion.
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
    SidebarSplit(
      mode: state.sidebar.mode,
      windowButtons: state.windowButtons,
      toggleWords: state.sidebar.toggle,
      toggleRinged: false,
      toggle: { send(.toggleSidebar) }
    ) { _ in
      SettingsSidebar(state: state.sidebar, send: send)
    } card: { slide in
      SettingsPane(state: state, slide: slide, send: send)
    }
    .background(Palette.settingsGround)
    .ignoresSafeArea()
    .sheet(isPresented: pairCodeShown) {
      if let pairCode = state.pairCode {
        PairCodeSheet(state: pairCode, send: send)
      }
    }
  }

  // The sheet goes away only when the window says so: Esc and Done ask, and what they end is the window's to end.
  private var pairCodeShown: Binding<Bool> {
    Binding(get: { state.showsPairCode }, set: { if !$0 { send(.closePairCode) } })
  }
}

#if DEBUG
  #Preview("Every section") {
    ScrollView {
      VStack(spacing: Spacing.l) {
        ForEach(PreviewStates.settingsSections, id: \.name) { sample in
          SettingsView(state: sample.state) { _ in }
            .frame(width: SettingsLayout.size.width, height: SettingsLayout.size.height)
        }
      }
    }
    .frame(height: SettingsLayout.size.height)
  }

  #Preview("Every section, dark") {
    ScrollView {
      VStack(spacing: Spacing.l) {
        ForEach(PreviewStates.settingsSections, id: \.name) { sample in
          SettingsView(state: sample.state) { _ in }
            .frame(width: SettingsLayout.size.width, height: SettingsLayout.size.height)
        }
      }
    }
    .frame(height: SettingsLayout.size.height)
    .preferredColorScheme(.dark)
  }

  #Preview("The sidebar folded away") {
    SettingsView(state: PreviewStates.settingsFolded) { _ in }
      .frame(width: SettingsLayout.size.width, height: SettingsLayout.size.height)
  }

  #Preview("Sections and the sidebar, as the window turns them") {
    SettingsMotionSample()
  }
#endif
