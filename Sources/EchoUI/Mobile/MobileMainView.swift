import SwiftUI

/// The window on iOS: the system's split view, with the home in its list and the chosen page or a visit beside it.
/// The picture's card (``PictureCard``) stands under the pages from the start, so its size is known before the first
/// picture comes and doesn't change as the bar shows. In a window that fills its screen a visit has the screen; in a
/// window nothing of the sort is asked, as the system's overlays there include the window's own buttons. A keyboard
/// takes none of the picture's room: the card rises at Fit as the state says. The sheet that scans a Mac's code is up
/// while the state has one, with the front end's camera in it, and a code read and taken is felt once. The home's card
/// of the Mac open here holds the front end's still of the visit's picture.
public struct MobileMainView<Picture: View, Recorder: View, Camera: View, Live: View>: View {
  let state: MobileMainState
  let send: (MobileEvent) -> Void
  let picture: Picture
  let recorder: Recorder
  let camera: Camera
  let live: Live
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
  // The picture's whole room, as it lays out.
  @State private var wholeRoom = CGSize.zero
  // The keys row's height, as it last laid out.
  @State private var rowHeight: CGFloat?
  // The strip of typed text's height, as it last laid out.
  @State private var stripHeight: CGFloat = 0

  /// Creates the window's content.
  ///
  /// - Parameters:
  ///   - state: What it draws.
  ///   - send: Receives what the person does.
  ///   - picture: The Mac's picture, shown while the stage has it.
  ///   - recorder: The view that takes the next key typed while Settings waits for a new control shortcut.
  ///   - camera: The camera that reads a Mac's code, shown while the scan sheet is up.
  ///   - live: The small still of the open visit's picture, shown on the home's card of its Mac.
  public init(
    state: MobileMainState,
    send: @escaping (MobileEvent) -> Void,
    @ViewBuilder picture: () -> Picture,
    @ViewBuilder recorder: () -> Recorder,
    @ViewBuilder camera: () -> Camera,
    @ViewBuilder live: () -> Live
  ) {
    self.state = state
    self.send = send
    self.picture = picture()
    self.recorder = recorder()
    self.camera = camera()
    self.live = live()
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
      HomeList(
        home: state.home,
        chosen: state.chosenRow(oneColumn: oneColumn),
        oneColumn: oneColumn,
        inSight: state.listInSight(oneColumn: oneColumn),
        live: live,
        send: send
      )
    } detail: {
      ZStack {
        // The picture's room reaches the window's sides and bottom whatever stands over them there, so no system bar
        // that shows over the picture moves it, and keeps clear of the screen's curved corners, its camera and the
        // home indicator, which the window's own safe area holds. The keys row is in the room, after the picture to
        // VoiceOver.
        PictureRoomLayout(fits: fitsRoom, keyboard: keyboardReach) {
          PictureCard(state: state.picture, cover: room.cover, tipDone: { send(.trackpadTipDone) }) {
            picture
          }
          .animation(reduceMotion ? nil : Motion.slide, value: showsRow)
          .opacity(showsPicture ? 1 : 0)
          .accessibilityHidden(!showsPicture)
          keyRow
        }
        .onGeometryChange(for: CGSize.self) { proxy in
          proxy.size
        } action: { size in
          wholeRoom = size
        }
        .overlay(alignment: .bottom) {
          loneStrip
        }
        .padding(cardInsets)
        .ignoresSafeArea(edges: [.horizontal, .bottom])
        stage
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .sheet(isPresented: Binding(get: { state.gestures != nil }, set: { if !$0 { send(.closeGestures) } })) {
        if let gestures = state.gestures {
          GestureList(state: gestures) { send(.closeGestures) }
            .presentationSizing(.form)
        }
      }
      .onChange(of: room, initial: true) { _, room in
        send(.pictureRoom(room))
      }
      .background {
        // Under the keyboard too: its glass shows what stands behind it, which is the window's black otherwise.
        ground
          .ignoresSafeArea()
      }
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
          MobileToolbar(
            bar: bar,
            windowItems: state.windowItems,
            savingCard: state.savingCard,
            width: pageWidth,
            oneColumn: oneColumn,
            reduceMotion: reduceMotion,
            send: send
          )
        }
      }
    }
    // While a picture shows, no keyboard makes room here: iPadOS gives this room for any app's keyboard, another's
    // beside Echo too, and within the split view's page it is counted twice. The keys row stands on Echo's own keyboard
    // alone, by the room the scene says it takes (``EnvironmentValues/keyboardRoom``).
    .ignoresSafeArea(showsPicture ? .keyboard : [], edges: .bottom)
    .background {
      // Measured from inside the room the keyboard is left out of: measured from outside it, a keyboard's room counts
      // as the window's own foot, and the picture's room shrinks for the keyboard.
      Color.clear
        .onGeometryChange(for: EdgeInsets.self) { proxy in
          proxy.safeAreaInsets
        } action: { insets in
          windowInsets = insets
        }
        .ignoresSafeArea(.keyboard)
    }
    // Asked of the system from outside the split view: asked from the page inside it, the status bar stays. Only while
    // the window fills its screen: in a window the system's overlays include the window's own buttons, which stay.
    .persistentSystemOverlays(visitHasScreen ? .hidden : .automatic)
    #if os(iOS)
      .statusBarHidden(visitHasScreen)
      // While controlling, a swipe from the top edge reaches the picture first, as the Mac's menu bar is there; while
      // watching nothing goes to the Mac, and the swipe brings down the iPad's own menu bar. While the room is a
      // trackpad down to its foot, a thumb low on it stays on it too, and going home takes a second swipe.
      .defersSystemGestures(
        on: state.deferredEdges(oneColumn: oneColumn, fillsScreen: fillsScreen, foot: room.foot)
      )
    #endif
    .sheet(isPresented: Binding(get: { state.settings != nil }, set: { if !$0 { send(.closeSettings) } })) {
      if let settings = state.settings {
        MobileSettingsView(state: settings, send: send) {
          recorder
        }
        .presentationSizing(.form)
      }
    }
    .sheet(isPresented: Binding(get: { state.scan != nil }, set: { if !$0 { send(.scan(.cancel)) } })) {
      if let scan = state.scan {
        ScanSheet(state: scan) {
          send(.scan(.cancel))
        } camera: {
          camera
        }
        .presentationSizing(.form)
      }
    }
    .sensoryFeedback(.success, trigger: state.scanReads)
  }

  @ViewBuilder private var stage: some View {
    switch state.stage {
    case .mac(let page):
      PageScroll {
        macPage(page)
      }
      .transition(PageEntrance.arriving(reduceMotion: reduceMotion))
    case .add(let page):
      PageScroll(alignment: .top) {
        AddMacPage(page: page, send: send)
      }
      // Pulling the page down looks for the Macs again, as on the home.
      .refreshable { send(.main(.lookAgain)) }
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

  // The keys row, as wide as the picture's room, whose layout stands it across the room's foot, with the strip of typed
  // text above it, under the row's tip and More's tray. Its height is its own, measured as it lays out.
  @ViewBuilder private var keyRow: some View {
    if let keys = state.keys {
      KeyRow(state: keys, send: { send(.keys($0)) }, strip: strip)
        .onGeometryChange(for: CGFloat.self) { proxy in
          proxy.size.height
        } action: { height in
          rowHeight = height
        }
        .transition(KeyRowEntrance.rising(reduceMotion: reduceMotion))
    }
  }

  // The strip of typed text while it shows, measured for the picture's room.
  private var strip: (some View)? {
    state.strip.map { strip in
      TypingStrip(state: strip) { send(.strip($0)) }
        .onGeometryChange(for: CGFloat.self) { proxy in
          proxy.size.height
        } action: { height in
          stripHeight = height
        }
    }
  }

  // The strip of typed text with no keys row to stand on, as with Never: as far above Echo's own keyboard, or the
  // room's foot, as it stands above the row.
  @ViewBuilder private var loneStrip: some View {
    if !showsRow, let strip {
      strip
        .padding(.bottom, keyboardReach + KeyRowLayout.lift)
    }
  }

  // How much of the room over the row the strip takes while it shows, with the lift under it.
  private var stripRoom: CGFloat {
    state.strip == nil ? .zero : stripHeight + KeyRowLayout.lift
  }

  // A Mac's page with what iOS adds in its two slots: above Open the name's field, as wide as the page once text is at
  // an accessibility size, where a name is cut in less; below it the away note, a paired Mac's facts, and the links
  // that rename and forget it.
  private func macPage(_ shown: MobileMacPageState) -> some View {
    MacPage(
      page: shown.page,
      send: { send(.main($0)) },
      above: {
        if let naming = shown.naming {
          NameField(field: naming, send: send)
            .frame(maxWidth: textSize.isAccessibilitySize ? nil : MainLayout.nameField)
        }
      },
      below: {
        if let away = shown.away {
          FormGroup(look: .page) {
            NoteRow(text: away.text, action: FormAction(title: away.addByName) { send(.main(.select(.add))) })
          }
          .padding(.top, Spacing.s)
        }
        if let facts = shown.facts {
          MacFacts(facts: facts, send: send)
            .padding(.top, Spacing.m)
        }
        if let links = shown.links {
          MacPageLinks(links: links, id: shown.page.id, editor: shown.page.editor, send: send)
        }
      }
    )
  }

  // What the page stands on: the lists' ground under a page of lists, the visit's own under a visit.
  private var ground: Color {
    state.stage.isListPage ? Palette.listGround : Palette.page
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

  // How far up from the foot of the picture's room Echo's own keyboard reaches, while it is up, with the gap the keys
  // row keeps over a full one.
  private var keyboardReach: CGFloat {
    max(.zero, keyboardRoom - cardInsets.bottom) + MainLayout.rowGap(over: keyboardRoom, row: showsRow)
  }

  // The picture's room and what stands at its foot, as they lay out: what the window tells of them.
  private var room: PictureRoom {
    PictureRoom(
      whole: wholeRoom,
      row: showsRow ? rowHeight : nil,
      keyboard: keyboardReach,
      strip: stripRoom
    )
  }

  // Whether the picture fits its room, which then ends above the keys row; at 100% it scrolls in the whole room.
  private var fitsRoom: Bool {
    state.picture?.chrome.scale != .actual
  }

  private var showsRow: Bool {
    state.keys != nil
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

#if DEBUG
  #Preview("Every state") {
    ScrollView {
      VStack(spacing: Spacing.l) {
        ForEach(PreviewStates.mobileMains, id: \.name) { sample in
          MobileMainView(state: sample.state) { _ in
          } picture: {
            PreviewStates.mobileStandIn(for: sample.state.picture)
          } recorder: {
            EmptyView()
          } camera: {
            ScanStandIn()
          } live: {
            PreviewStates.wallpaper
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
            PreviewStates.mobileStandIn(for: sample.state.picture)
          } recorder: {
            EmptyView()
          } camera: {
            ScanStandIn()
          } live: {
            PreviewStates.wallpaper
          }
          .frame(width: PreviewStates.iPadSize.width, height: PreviewStates.iPadSize.height)
        }
      }
    }
    .frame(height: PreviewStates.iPadSize.height)
    .preferredColorScheme(.dark)
  }
#endif
