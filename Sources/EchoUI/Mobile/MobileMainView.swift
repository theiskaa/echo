import SwiftUI

/// The window on iOS: the system's split view, with the Macs in its sidebar and the chosen page or a visit beside them.
/// The picture's card (``PictureCard``) stands under the pages from the start, so its size is known before the first
/// picture comes and doesn't change as the bar shows. While a visit is in sight in a window that fills its screen, the
/// visit has the screen: the home indicator is asked to dim and the status bar hides, and while the person controls the
/// Mac the system's gestures from the top edge wait for a second swipe; in a window none of that is asked, as the
/// system's overlays there include the window's own buttons. While the person controls the Mac, the keys row
/// (``KeyRow``) stands across the foot of the picture's room, over the picture, and rides on top of Echo's own keyboard
/// while it is up, never another app's; the row and any keyboard coming and going never resize the picture, and the
/// card rises at Fit as the state says, the bar's own ground showing under its controls while it has. The window tells
/// the picture's room, and how far up its foot the row reaches, as they change. Settings' shortcut card takes the next
/// key typed through the recorder given. Help › Gestures shows in a sheet of its own (``GestureList``).
public struct MobileMainView<Picture: View, Recorder: View>: View {
  let state: MobileMainState
  let send: (MobileEvent) -> Void
  let picture: Picture
  let recorder: Recorder
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.dynamicTypeSize) private var textSize
  @Environment(\.horizontalSizeClass) private var widthClass
  @Environment(\.windowFillsScreen) private var fillsScreen
  @Environment(\.keyboardRoom) private var keyboardRoom
  // The page's width, as the bar measures its words again when they change but not when the page's width does.
  @State private var pageWidth: CGFloat = 0
  // The window's own safe area, measured outside the split view so a sidebar shown over the page doesn't change it,
  // and without the keyboard's room.
  @State private var windowInsets = EdgeInsets()
  // The picture's room in the window, which the card's lift reckons with.
  @State private var pictureRoom = CGRect.zero
  // The keys row's top in the window, while it shows.
  @State private var rowTop: CGFloat?

  /// Creates the window's content.
  ///
  /// - Parameters:
  ///   - state: What it draws.
  ///   - send: Receives what the person does.
  ///   - picture: The Mac's picture, shown while the stage has it.
  ///   - recorder: The view that takes the next key typed while Settings waits for a new control shortcut.
  public init(
    state: MobileMainState,
    send: @escaping (MobileEvent) -> Void,
    @ViewBuilder picture: () -> Picture,
    @ViewBuilder recorder: () -> Recorder
  ) {
    self.state = state
    self.send = send
    self.picture = picture()
    self.recorder = recorder()
  }

  /// The view's content.
  public var body: some View {
    NavigationSplitView(
      columnVisibility: Binding(
        get: { state.columns.visibility },
        set: {
          if let made = MobileColumns($0, oneColumn: oneColumn) {
            send(.columns(made))
          }
        }
      ),
      preferredCompactColumn: Binding(get: { state.front.column }, set: { if $0 == .sidebar { send(.goBack) } })
    ) {
      MobileSidebar(state: state, send: send)
    } detail: {
      ZStack {
        // The picture's room reaches the window's sides and bottom whatever stands over them there, so nothing that
        // shows over the picture moves it, and keeps clear of the screen's curved corners, its camera and the home
        // indicator, which the window's own safe area holds.
        PictureCard(state: state.picture) {
          picture
        }
        .onGeometryChange(for: CGRect.self) { proxy in
          proxy.frame(in: .global)
        } action: { frame in
          pictureRoom = frame
        }
        .padding(cardInsets)
        .ignoresSafeArea(edges: [.horizontal, .bottom])
        .opacity(showsPicture ? 1 : 0)
        .accessibilityHidden(!showsPicture)
        stage
        keyRow
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .sheet(isPresented: Binding(get: { state.gestures != nil }, set: { if !$0 { send(.closeGestures) } })) {
        if let gestures = state.gestures {
          GestureList(state: gestures) { send(.closeGestures) }
            .presentationSizing(.form)
        }
      }
      .onChange(of: pictureRoom.size, initial: true) { _, room in
        send(.pictureRoom(room))
      }
      .onChange(of: cover, initial: true) { _, cover in
        send(.cover(cover))
      }
      .background(Palette.page)
      .onGeometryChange(for: CGFloat.self) { proxy in
        proxy.size.width
      } action: { width in
        pageWidth = width
      }
      .toolbarTitleDisplayMode(.inline)
      // With the editor's role the system's bar keeps its title at the leading side, in any room.
      .toolbarRole(.editor)
      #if os(iOS)
        .toolbarBackground(Palette.page, for: .navigationBar)
        .toolbarBackgroundVisibility(cardRisen ? .visible : .hidden, for: .navigationBar)
      #endif
      .toolbar {
        if let bar = state.bar {
          // The words stand in the title's place and not at the bar's leading side itself: there the bar lays a view
          // as narrow as the view can be, which leaves no name, and puts one too wide for it away with the button.
          // In the title's place they get what they ask for, or the room the bar has free when that is less. The bar
          // measures them again as they change, but not as the page's width does, so they are made again for each
          // width of the page, as when it turns or folds.
          ToolbarItem(placement: .principal) {
            title(bar)
              .id(pageWidth)
          }
          // The Mac's own controls, on their own faces: the system's glass behind them would be a second capsule. A
          // window one column wide has no room for them beside the Mac's name, so they fold into one menu there.
          if let controls = bar.controls, oneColumn {
            ToolbarItem(placement: .primaryAction) {
              HeaderControls(state: controls, pulse: bar.pulse, folded: true) {
                send(.main($0))
              } more: {
                // The keys row's Show Keys, as the menu bar has it, for a phone, which has no menu bar.
                if let keysItem = state.keysItem {
                  Button(keysItem, systemImage: KeyRowSymbols.keyboard) { send(.toggleKeys) }
                }
              }
            }
          } else if let controls = bar.controls {
            ToolbarItem(placement: .primaryAction) {
              // At the trailing side of the room the bar gives them, beside Disconnect, whichever of their widths fits.
              HeaderControls(state: controls, pulse: bar.pulse) { send(.main($0)) }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .sharedBackgroundVisibility(.hidden)
          }
          if let leave = bar.leave {
            ToolbarItem(placement: .primaryAction) {
              Button(leave) { send(.main(.viewer(.leave))) }
            }
          }
        }
      }
    }
    // While a picture shows, no keyboard makes room here: iPadOS gives this room for any app's keyboard, another's
    // beside Echo too, and within the split view's page it is counted twice. The keys row stands on Echo's own keyboard
    // alone, by the room the scene says it takes (``EnvironmentValues/keyboardRoom``).
    .ignoresSafeArea(showsPicture ? .keyboard : [], edges: .bottom)
    .background {
      Color.clear
        .ignoresSafeArea(.keyboard)
        .onGeometryChange(for: EdgeInsets.self) { proxy in
          proxy.safeAreaInsets
        } action: { insets in
          windowInsets = insets
        }
    }
    // Asked of the system from outside the split view: asked from the page inside it, the status bar stays. Only while
    // the window fills its screen: in a window the system's overlays include the window's own buttons, which stay.
    .persistentSystemOverlays(visitHasScreen ? .hidden : .automatic)
    #if os(iOS)
      .statusBarHidden(visitHasScreen)
      // While controlling, a swipe from the top edge reaches the picture first, as the Mac's menu bar is there; while
      // watching nothing goes to the Mac, and the swipe brings down the iPad's own menu bar.
      .defersSystemGestures(on: visitHasScreen && state.controlInSight(oneColumn: oneColumn) ? .top : [])
    #endif
    .sheet(isPresented: Binding(get: { state.settings != nil }, set: { if !$0 { send(.closeSettings) } })) {
      if let settings = state.settings {
        MobileSettingsView(state: settings, send: send) {
          recorder
        }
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
      PageScroll(alignment: .top) {
        AddMacPage(page: page, send: send)
      }
      .transition(PageEntrance.arriving(reduceMotion: reduceMotion))
    case .connecting(let message):
      PageScroll {
        ConnectingPage(message: message) { send(.main(.viewer($0))) }
      }
      .transition(PageEntrance.arriving(reduceMotion: reduceMotion))
    case .message(let message):
      PageScroll {
        ViewerMessageView(message: message, ground: Palette.page) { send(.main(.viewer($0))) }
      }
    case .picture, .ground:
      EmptyView()
    }
  }

  // The bar's words: whole where the bar gives them the room they take, and where it gives less, sharing it by their
  // own rule (``HeaderTitle``), from the leading edge so the name stands where it does on every page. Given exactly
  // the room they take, the two in their stack alone can still cut the state: the stack offers the state half the
  // room first where its words are a little shorter than the name, as its dot and gap don't shrink.
  private func title(_ bar: HeaderState) -> some View {
    ViewThatFits(in: .horizontal) {
      HeaderTitle(header: bar)
        .fixedSize()
      HeaderTitle(header: bar)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  // The keys row across the foot of the picture's room, as wide as the card, after the picture to VoiceOver, on top of
  // Echo's own keyboard while it is up.
  @ViewBuilder private var keyRow: some View {
    if let keys = state.keys {
      KeyRow(state: keys) { send(.keys($0)) }
        .onGeometryChange(for: CGFloat.self) { proxy in
          proxy.frame(in: .global).minY
        } action: { top in
          rowTop = top
        }
        .onDisappear { rowTop = nil }
        .padding(rowInsets)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .ignoresSafeArea(edges: [.horizontal, .bottom])
    }
  }

  // A Mac's page with what iOS adds in its two slots. The name's field is as wide as the page once text is at an
  // accessibility size, where a name is cut in less.
  private func macPage(_ page: MacPageState, naming: NameFieldState?, away: AwayNoteState?) -> some View {
    MacPage(
      page: page,
      send: { send(.main($0)) },
      above: {
        if let naming {
          NameField(field: naming, send: send)
            .frame(maxWidth: textSize.isAccessibilitySize ? nil : MobileLayout.nameField)
        }
      },
      below: {
        if let away {
          FormGroup(look: .page) {
            NoteRow(text: away.text, action: FormAction(title: away.addByName) { send(.main(.select(.add))) })
          }
          .padding(.top, Spacing.s)
        }
      }
    )
  }

  // The card's room from the window's sides and bottom: its inset, or the window's safe area where that is more.
  private var cardInsets: EdgeInsets {
    EdgeInsets(
      top: 0,
      leading: max(WindowChrome.cardInset, windowInsets.leading),
      bottom: max(WindowChrome.cardInset, windowInsets.bottom),
      trailing: max(WindowChrome.cardInset, windowInsets.trailing)
    )
  }

  // The keys row's room from the window's sides and bottom: the card's, or above a keyboard that is up.
  private var rowInsets: EdgeInsets {
    var insets = cardInsets
    insets.top = .zero
    insets.bottom = max(insets.bottom, keyboardRoom)
    return insets
  }

  // How far up from the foot of the picture's room the keys row reaches, while it shows.
  private var cover: CGFloat? {
    rowTop.map { pictureRoom.maxY - $0 }
  }

  // Whether the picture's card has risen, its top under the bar.
  private var cardRisen: Bool {
    (state.picture?.lift ?? .zero) > .zero
  }

  private var showsPicture: Bool {
    state.stage == .picture
  }

  // Whether a visit's picture is in sight in a window that fills its screen: the status bar and the home indicator give
  // way to it then, and only then, and the system's gestures from the top edge too while the person controls the Mac.
  private var visitHasScreen: Bool {
    state.visitInSight(oneColumn: oneColumn) && fillsScreen
  }

  // The split view's own measure: one column wide, it shows the list or the page.
  private var oneColumn: Bool {
    widthClass == .compact
  }
}

extension MobileMainView where Recorder == EmptyView {
  /// Creates the window's content with no view to take a new control shortcut, as where none is recorded.
  ///
  /// - Parameters:
  ///   - state: What it draws.
  ///   - send: Receives what the person does.
  ///   - picture: The Mac's picture, shown while the stage has it.
  public init(state: MobileMainState, send: @escaping (MobileEvent) -> Void, @ViewBuilder picture: () -> Picture) {
    self.init(state: state, send: send, picture: picture) {
      EmptyView()
    }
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
