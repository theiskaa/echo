import SwiftUI

/// The iPad's window: its Macs in a sidebar, and beside them the page of the one chosen or the page for adding one, or
/// a visit under its bar. A window one column wide shows the list or the page, whichever the state says is in front,
/// with the system's way back from the page. Every state stands on the page's ground, and a page taller than its room
/// scrolls. The bar is the system's toolbar with no ground of its own: the visit's name and state at its leading
/// side, as the Mac's header draws them, and the button that leaves it at its trailing side. The picture is the
/// caller's view, a card on the same ground (``PictureCard``): its room starts straight under the bar and stands the
/// card's inset from the window's sides and bottom. It is there from the start under the pages, so its size is known
/// before the first picture comes and doesn't change as the bar shows.
public struct MobileMainView<Picture: View>: View {
  let state: MobileMainState
  let send: (MobileEvent) -> Void
  let picture: Picture
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  /// Creates the window's content.
  ///
  /// - Parameters:
  ///   - state: What it draws.
  ///   - send: Receives what the person does.
  ///   - picture: The Mac's picture, shown while the stage has it.
  public init(state: MobileMainState, send: @escaping (MobileEvent) -> Void, @ViewBuilder picture: () -> Picture) {
    self.state = state
    self.send = send
    self.picture = picture()
  }

  /// The view's content.
  public var body: some View {
    NavigationSplitView(
      preferredCompactColumn: Binding(get: { state.front.column }, set: { if $0 == .sidebar { send(.goBack) } })
    ) {
      MobileSidebar(state: state, send: send)
    } detail: {
      ZStack {
        // The picture's room reaches the window's sides and bottom whatever stands over them there, so nothing that
        // shows over the picture moves it.
        PictureCard(state: state.picture) {
          picture
        }
        .padding([.horizontal, .bottom], WindowChrome.cardInset)
        .ignoresSafeArea(edges: [.horizontal, .bottom])
        .opacity(showsPicture ? 1 : 0)
        .accessibilityHidden(!showsPicture)
        stage
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .background(Palette.page)
      .toolbarTitleDisplayMode(.inline)
      // With the editor's role the system's bar keeps its title at the leading side, in any room.
      .toolbarRole(.editor)
      #if os(iOS)
        .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
      #endif
      .toolbar {
        if let bar = state.bar {
          // The words stand in the title's place and not at the bar's leading side itself: there the bar lays a view
          // as narrow as the view can be, which leaves no name, and puts one too wide for it away with the button.
          // In the title's place they get what they ask for, or the room the bar has free when that is less.
          ToolbarItem(placement: .principal) {
            HeaderTitle(header: bar)
          }
          if let leave = bar.leave {
            ToolbarItem(placement: .primaryAction) {
              Button(leave) { send(.main(.viewer(.leave))) }
            }
          }
        }
      }
    }
    .sheet(isPresented: Binding(get: { state.settings != nil }, set: { if !$0 { send(.closeSettings) } })) {
      if let settings = state.settings {
        MobileSettingsView(state: settings, send: send)
      }
    }
  }

  @ViewBuilder private var stage: some View {
    switch state.stage {
    case .mac(let page, let naming, let addByName):
      PageScroll {
        MacPage(page: page, send: { send(.main($0)) }) {
          if let naming {
            NameField(field: naming, send: send)
          }
        } below: {
          if let addByName {
            Button(addByName) { send(.main(.select(.add))) }
              .buttonStyle(.capsule(.plain, .large))
          }
        }
      }
      .transition(PageEntrance.arriving(reduceMotion: reduceMotion))
    case .add(let page):
      PageScroll {
        AddMacPage(page: page, send: send)
      }
      .transition(PageEntrance.arriving(reduceMotion: reduceMotion))
    case .connecting(let message):
      PageScroll {
        ConnectingPage(message: message) { send(.main(.viewer($0))) }
          // Clear of the room's sides: in a room as narrow as a phone's its lines would reach them.
          .padding(.horizontal, Spacing.xl)
      }
      .transition(PageEntrance.arriving(reduceMotion: reduceMotion))
    case .message(let message):
      PageScroll {
        ViewerMessageView(message: message, ground: Palette.page) { send(.main(.viewer($0))) }
          .padding(.horizontal, Spacing.xl)
      }
    case .picture:
      EmptyView()
    }
  }

  private var showsPicture: Bool {
    state.stage == .picture
  }
}

#if DEBUG
  #Preview("Every state") {
    ScrollView {
      VStack(spacing: Spacing.l) {
        ForEach(PreviewStates.mobileMains, id: \.name) { sample in
          MobileMainView(state: sample.state) { _ in
          } picture: {
            PreviewStates.mobileStandIn
          }
          .frame(width: PreviewStates.iPadSize.width, height: PreviewStates.iPadSize.height)
        }
      }
    }
    .frame(height: PreviewStates.iPadSize.height)
  }

  #Preview("Every state, dark") {
    ScrollView {
      VStack(spacing: Spacing.l) {
        ForEach(PreviewStates.mobileMains, id: \.name) { sample in
          MobileMainView(state: sample.state) { _ in
          } picture: {
            PreviewStates.mobileStandIn
          }
          .frame(width: PreviewStates.iPadSize.width, height: PreviewStates.iPadSize.height)
        }
      }
    }
    .frame(height: PreviewStates.iPadSize.height)
    .preferredColorScheme(.dark)
  }
#endif
