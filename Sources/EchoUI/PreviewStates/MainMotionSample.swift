#if DEBUG
  import SwiftUI

  /// The window's motion, to watch in a preview: open a Mac and see connecting give way to the picture as the sidebar
  /// slides away and the card darkens, bring the sidebar over the picture and put it away, ask to switch, disconnect,
  /// and hide or show the sidebar with no Mac shown, all as the window would. Over an introduction, any of its buttons
  /// draws it back into the card, and Finish setting up brings it out again.
  struct MainMotionSample: View {
    @State var state = PreviewStates.mainHome
    @State private var visit = 0
    // How long connecting shows before the picture arrives.
    private let connecting = Wait(.seconds(1.2))

    var body: some View {
      MainView(state: state, send: apply) {
        PreviewStates.wallpaper
      }
      .frame(width: PreviewStates.mainSize.width, height: PreviewStates.mainSize.height)
      .task(id: visit) {
        guard visit > 0, await connecting.lasts() else { return }
        arrive()
      }
    }

    // What the window does with each event, near enough to watch the motion.
    private func apply(_ event: MainWindowEvent) {
      switch event {
      case .main(.toggleSidebar) where state.isOnStage:
        state.sidebar.overlay.toggle()
      case .main(.toggleSidebar):
        state.sidebar.mode = state.sidebar.mode == .hidden ? .shown : .hidden
      case .main(.dismissSidebarOverlay):
        state.sidebar.overlay = false
      case .main(.open):
        state.header = PreviewStates.headerConnecting
        state.stage = .connecting(PreviewStates.connecting)
        visit += 1
      case .main(.select) where state.isOnStage:
        state.sidebar.overlay = false
        state.prompt = PreviewStates.switchPrompt
      case .main(.stay):
        state.prompt = nil
      case .main(.introduction(.resume)):
        state = PreviewStates.mainIntroducing
      case .main(.introduction(.next)), .main(.introduction(.skip)), .main(.introduction(.back)):
        state = PreviewStates.mainFinishing
      case .main(.viewer(.leave)), .main(.confirmSwitch):
        visit = 0
        state = PreviewStates.mainHome
      default:
        break
      }
    }

    private func arrive() {
      var arrived = PreviewStates.mainOnStage
      arrived.hint?.visit = visit
      state = arrived
    }
  }
#endif
