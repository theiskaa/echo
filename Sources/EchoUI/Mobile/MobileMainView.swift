import SwiftUI

/// The iPad's window: its Macs in a sidebar, and beside them the page of the one chosen or the page for adding one, or
/// a visit under its bar. A window one column wide shows the list or the page, whichever the state says is in front,
/// with the system's way back from the page. Every state stands on the page's ground, and a page taller than its room
/// scrolls. The bar is the system's toolbar with no ground of its own: the visit's name and state at its leading
/// side, as the Mac's header draws them, and the button that leaves it at its trailing side. The picture is the
/// caller's view, a card on the same ground (``PictureCard``): its room starts straight under the bar and stands the
/// card's inset from the window's sides and bottom. It is there from the start under the pages, so its size is known
/// before the first picture comes and doesn't change as the bar shows. While a picture shows it has the whole window:
/// the state sends the sidebar away, the system's own button brings it back over the picture, the home indicator is
/// asked to dim, and in a window that fills its screen the status bar hides, so the bar is all that is above the
/// picture.
public struct MobileMainView<Picture: View>: View {
  let state: MobileMainState
  let send: (MobileEvent) -> Void
  let picture: Picture
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.dynamicTypeSize) private var textSize
  @Environment(\.horizontalSizeClass) private var widthClass
  @Environment(\.windowFillsScreen) private var fillsScreen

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
      // One column wide, the split view shows one of the two whatever its columns are, and what it says of them there
      // says nothing of the list.
      columnVisibility: Binding(
        get: { state.columns.visibility },
        set: { if widthClass != .compact { send(.columns(MobileColumns($0))) } }
      ),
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
    // Asked of the system from outside the split view: asked from the page inside it, the status bar stays.
    .persistentSystemOverlays(pictureInSight ? .hidden : .automatic)
    #if os(iOS)
      .statusBarHidden(pictureInSight && fillsScreen)
    #endif
    .sheet(isPresented: Binding(get: { state.settings != nil }, set: { if !$0 { send(.closeSettings) } })) {
      if let settings = state.settings {
        MobileSettingsView(state: settings, send: send)
          .presentationSizing(.form.fitted(horizontal: false, vertical: true))
      }
    }
  }

  @ViewBuilder private var stage: some View {
    switch state.stage {
    case .mac(let page, let naming, let away):
      PageScroll {
        macPage(page, naming: naming, away: away)
      }
      .transition(PageEntrance.arriving(reduceMotion: reduceMotion))
    case .add(let page):
      AddMacPage(page: page, send: send)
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

  // A Mac's page with what iOS adds in its two slots. The page keeps clear of the room's sides, which in a narrow
  // room are nearer than the page is wide. The name's field is as wide as Open is at its least, and as the page once
  // text is at an accessibility size, where a name is cut in less. The away note is a group that reads from its
  // leading edge, though the page centres its lines.
  private func macPage(_ page: MacPageState, naming: NameFieldState?, away: AwayNoteState?) -> some View {
    MacPage(page: page, send: { send(.main($0)) }) {
      if let naming {
        NameField(field: naming, send: send)
          .frame(maxWidth: textSize.isAccessibilitySize ? nil : ControlLayout.pageButtonMinWidth)
      }
    } below: {
      if let away {
        FormGroup(look: .page) {
          NoteRow(text: away.text, action: away.addByName) { send(.main(.select(.add))) }
        }
        .multilineTextAlignment(.leading)
        .padding(.top, Spacing.s)
      }
    }
    .padding(.horizontal, Spacing.xl)
  }

  private var showsPicture: Bool {
    state.stage == .picture
  }

  // Whether the picture is in sight: the stage has it and, in a window one column wide, its page is the one in front.
  // With the list in front there, the list has its status bar.
  private var pictureInSight: Bool {
    showsPicture && (widthClass != .compact || state.front == .page)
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
