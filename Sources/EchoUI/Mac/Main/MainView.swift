import SwiftUI

/// The main window's content: the sidebar on the window's ground beside the card, which shows a Mac's page, a visit's
/// message or its picture. The picture is the caller's view, framed at ``MainState/pictureRoom``. The introduction
/// stands over all of it while there is one; what is under it is there already, and takes nothing.
public struct MainView<Picture: View>: View {
  let state: MainState
  let send: (MainWindowEvent) -> Void
  let picture: Picture
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  /// Creates the window's content.
  ///
  /// - Parameters:
  ///   - state: What it draws.
  ///   - send: Receives what the person does.
  ///   - picture: The other Mac's picture, shown while the stage has it.
  public init(state: MainState, send: @escaping (MainWindowEvent) -> Void, @ViewBuilder picture: () -> Picture) {
    self.state = state
    self.send = send
    self.picture = picture()
  }

  /// The view's content.
  public var body: some View {
    ZStack {
      // Disabled, so nothing in it offers the splash's disc a place either.
      window
        .disabled(state.introduction != nil)
        .accessibilityHidden(state.introduction != nil)
        .environment(\.isUnderIntroduction, state.introduction != nil)
      introduction
    }
    // Outside what is disabled, or its buttons would be too.
    .sheet(isPresented: showsCode) {
      if let code = state.introduction?.code {
        PairCodeSheet(state: code, send: settings)
          #if os(macOS)
            // Reopen under this sheet quits Echo, which AppKit stops while a sheet is up.
            .presentationPreventsAppTermination(false)
          #endif
      }
    }
  }

  private var window: some View {
    SidebarSplit(
      mode: state.sidebar.mode,
      overlay: state.sidebar.overlay,
      layout: state.layout,
      chromeShare: state.chromeShare,
      windowButtons: state.windowButtons,
      toggleWords: state.sidebar.toggle,
      toggle: { send(.main(.toggleSidebar)) },
      dismissOverlay: { send(.main(.dismissSidebarOverlay)) }
    ) { overCard in
      // Shown over the card, the editor is that copy's alone (``SidebarState/besideCard``).
      Sidebar(state: overCard ? state.sidebar : state.sidebar.besideCard, send: send)
    } card: { slide in
      Card(state: state, slide: slide, send: send, picture: picture)
    }
    .background(Colors.groundRecessed)
    .environment(\.hoverPaused, state.isResizing)
    .ignoresSafeArea()
  }

  // On a container of its own, so its coming and going moves nothing under it.
  private var introduction: some View {
    ZStack {
      if let introduction = state.introduction {
        MacIntroductionView(state: introduction) { send(.main($0)) }
          .transition(reduceMotion ? AnyTransition(.opacity) : AnyTransition(DrawnBack(card: state.cardInsets)))
      }
    }
    .animation(introductionMotion, value: state.introduction != nil)
  }

  private var introductionMotion: Animation? {
    guard state.drawsIntroduction else {
      return nil
    }
    return reduceMotion ? Motion.reduced : Motion.slide
  }

  private var showsCode: Binding<Bool> {
    Binding {
      state.introduction?.showsCode ?? false
    } set: { shows in
      if !shows {
        settings(.closePairCode)
      }
    }
  }

  private func settings(_ event: SettingsEvent) {
    send(.main(.introduction(.settings(event))))
  }
}

#if DEBUG
  #Preview("The sidebar over the card, narrow") {
    MainView(state: PreviewStates.mainNarrowOverCard) { _ in
    } picture: {
      PreviewStates.wallpaper
    }
    .frame(width: PreviewStates.narrowSize.width, height: PreviewStates.narrowSize.height)
  }

  @MainActor private func mainWindows() -> some View {
    ScrollView {
      VStack(spacing: Spacing.l) {
        ForEach(PreviewStates.mains, id: \.name) { sample in
          MainView(state: sample.state) { _ in
          } picture: {
            PreviewStates.wallpaper
          }
          .frame(width: PreviewStates.mainSize.width, height: PreviewStates.mainSize.height)
        }
      }
    }
    .frame(height: PreviewStates.mainSize.height)
  }

  #Preview("The introduction, drawn back by its buttons") {
    MainMotionSample(state: PreviewStates.mainIntroducing)
  }

  #Preview("Every state") {
    mainWindows()
  }

  #Preview("Every state, dark") {
    mainWindows()
      .preferredColorScheme(.dark)
  }
#endif
