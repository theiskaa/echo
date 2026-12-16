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
  // The strip of typed text's height, as it last laid out.
  @State private var stripHeight: CGFloat = 0
  // The page's whole size, its safe area and the bar's room included, which the rail beside a picture is measured in.
  @State private var pageWhole = CGSize.zero
  // A key's height at the person's text size, which the rail's width follows.
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var scaledKey = KeyRowLayout.key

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
    NavigationSplitView(columnVisibility: columns, preferredCompactColumn: front) {
      HomeList(
        home: state.home,
        chosen: state.chosenRow(oneColumn: oneColumn),
        oneColumn: oneColumn,
        inSight: state.listInSight(oneColumn: oneColumn),
        live: live,
        send: send
      )
      .navigationSplitViewColumnWidth(HomeLayout.listColumn)
    } detail: {
      page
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
    // the window fills its screen: in a window the system's overlays include the window's own buttons, which stay. The
    // status bar hides only where the window's top keeps its room anyway, so the bar never takes its place.
    .persistentSystemOverlays(visitHasScreen ? .hidden : .automatic)
    #if os(iOS)
      .statusBarHidden(
        StatusBarRule.hides(visit: visitHasScreen, fillsScreen: fillsScreen, top: windowInsets.top)
      )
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
        // The window's width, not the sheet's own, which a form makes compact, says which sheet it is.
        ScanSheet(state: scan, rises: widthClass != .regular, send: send) {
          camera
        }
      }
    }
  }

  // The page beside the list: the picture's room, the stage's page over it, and the visit's bar, or beside a picture
  // that has the page's whole height, the rail in the bar's place.
  private var page: some View {
    ZStack {
      pictureRoom
      rail
      stage
    }
    // Exactly the room it is offered, never what stands in it: the rail and the picture's room are sized from the
    // page's measure, safe area included, so a page that grew to fit them would measure larger and grow again, without
    // end while a keyboard takes the page's foot, as one does going down as the device turns.
    .frame(minWidth: .zero, maxWidth: .infinity, minHeight: .zero, maxHeight: .infinity)
    .sheet(isPresented: Binding(get: { state.gestures != nil }, set: { if !$0 { send(.closeGestures) } })) {
      if let gestures = state.gestures {
        GestureList(state: gestures, again: { send(.showLesson) }) { send(.closeGestures) }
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
    // The page's whole size: its own and its safe area's, which the bar's room is part of while it shows.
    .onGeometryChange(for: CGSize.self) { proxy in
      let insets = proxy.safeAreaInsets
      return CGSize(
        width: proxy.size.width + insets.leading + insets.trailing,
        height: proxy.size.height + insets.top + insets.bottom
      )
    } action: { size in
      pageWhole = size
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
      // Beside a picture at the page's whole height the rail holds what the bar would.
      .toolbarVisibility(stand == nil ? .automatic : .hidden, for: .navigationBar)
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

  // The picture's room reaches the window's sides and bottom whatever stands over them there, so no system bar that
  // shows over the picture moves it, and keeps clear of the screen's curved corners, its camera and the home indicator,
  // which the window's own safe area holds. The keys row's place is in the room, after the picture to VoiceOver.
  private var pictureRoom: some View {
    PictureRoomLayout(fits: fitsRoom, rests: restsAtFit, room: room, display: state.picture?.shape) {
      PictureCard(
        state: state.picture,
        room: room,
        fits: fitsRoom,
        besideRail: stand != nil,
        deckTakes: deckTakes,
        skipLesson: { send(.skipLesson) },
        take: { send(.main(.viewer(.control))) },
        wantSound: { send(.main(.viewer(.wantSound($0)))) },
        act: { send(.main(.viewer(state.picture?.chrome.transferAction ?? .bringFiles))) },
        cancelTransfer: { send(.main(.viewer(.cancelTransfer))) }
      ) {
        picture
      }
      // On the change's own curve where it comes with one, as Echo's keyboard's beside the rail, else on the slide.
      .transaction(value: showsSlot) { change in
        change.animation = reduceMotion ? nil : change.animation ?? Motion.slide
      }
      .opacity(showsPicture ? 1 : 0)
      .accessibilityHidden(!showsPicture)
      keyRow
    }
    // The picture and the row under it go between the room's top and its middle as one move where the person changes
    // the way they point; watching and controlling move them on that switch's own spring.
    .animation(reduceMotion ? nil : Motion.slide, value: room.deck)
    // The room the keys row's dial stays inside, under the window's bar.
    .coordinateSpace(KeyRowLayout.room)
    .onGeometryChange(for: CGSize.self) { proxy in
      proxy.size
    } action: { size in
      wholeRoom = size
    }
    .overlay(alignment: .bottom) {
      loneStrip
    }
    .padding(cardInsets)
    .ignoresSafeArea(edges: stand == nil ? [.horizontal, .bottom] : .all)
  }

  // The rail beside a picture at the page's whole height, where the page gives the picture more room that way.
  @ViewBuilder private var rail: some View {
    if let stand, let bar = state.bar {
      // Over a clear room the page's size, which the rail, placed in the page's whole size, never makes larger.
      Color.clear
        .overlay(alignment: .topLeading) {
          StageRail(
            bar: bar,
            items: state.windowItems,
            keys: state.keys,
            watching: state.picture?.watching,
            side: stand.side,
            panelWidth: stand.picture.width * RailLayout.panelShare,
            keyboardUp: keyboardRoom > .zero,
            send: send
          )
          .coordinateSpace(KeyRowLayout.room)
          .frame(width: stand.rail.width, height: stand.rail.height)
          .offset(x: stand.rail.minX, y: stand.rail.minY)
          // On the curve Echo's keyboard comes and goes on, which the keys row it hands its keys to rides.
          .transaction(value: keyboardRoom > .zero) { change in
            change.animation = reduceMotion ? Motion.reduced : change.animation
          }
        }
        .ignoresSafeArea()
    }
  }

  // Where the picture and the rail stand where the page gives the picture more room beside a rail than under the bar,
  // with the keys row at its foot (``StageStand``); nil while they stand under the bar, and while no picture shows.
  private var stand: StageStand? {
    guard showsPicture, state.bar != nil else {
      return nil
    }
    return StageStand.rail(
      page: pageWhole,
      insets: windowInsets,
      key: scaledKey,
      row: KeyRowFit.height(key: scaledKey),
      leftHanded: state.picture?.padPlaces.leftHanded ?? false,
      toEdge: zoomed
    )
  }

  // Whether the picture rests zoomed past Fit, where its room runs to the page's outer edge beside the rail: only once
  // a zoom rests, so the room never changes under a zoom on its way.
  private var zoomed: Bool {
    let past = state.picture?.shownHeight != nil || state.picture?.chrome.scale == .actual
    return past && state.picture?.zoomMoves != true
  }

  // The columns in sight, as the state has them; the person's change of them is sent.
  private var columns: Binding<NavigationSplitViewVisibility> {
    Binding(
      get: { state.columns.visibility },
      set: {
        if let made = MobileColumns($0, oneColumn: oneColumn) {
          send(.columns(made))
        }
      }
    )
  }

  // The column in front where the window is one column wide; the system's way back to the list is sent.
  private var front: Binding<NavigationSplitViewColumn> {
    Binding(get: { state.front.column }, set: { if $0 == .sidebar { send(.goBack) } })
  }

  // The stage's page. A visit's note, connecting or a message, is one page whatever it says, so connecting giving way
  // to how it ended, and Try Again, change what it says in place (``VisitNotePage``).
  @ViewBuilder private var stage: some View {
    if let note = state.stage.note {
      VisitNotePage(note: note, ground: Palette.page) { send(.main(.viewer($0))) }
        .transition(PageEntrance.arriving(reduceMotion: reduceMotion))
    }
    switch state.stage {
    case .mac(let page):
      PageScroll {
        HomeMacPage(shown: page, send: send)
      }
      .transition(PageEntrance.arriving(reduceMotion: reduceMotion))
    case .add(let page):
      PageScroll(alignment: .top) {
        AddMacPage(page: page, send: send)
      }
      // Pulling the page down looks for the Macs again, as on the home.
      .refreshable { send(.main(.lookAgain)) }
      .transition(PageEntrance.arriving(reduceMotion: reduceMotion))
    case .connecting, .message, .picture, .ground:
      EmptyView()
    }
  }

  // The keys row's place, as wide as the picture's room, whose layout stands it across the room's foot: the keys row,
  // with the strip of typed text above it, under the row's tip and More's tray, or while the person watches a Mac they
  // may control, the watching bar in the row's place, which Take Control turns into the row; where the trackpad under
  // the picture holds Take Control, the row stands in its place instead, dimmed as its keys don't send. While they
  // control with the row away, as with a hardware keyboard or Never, the place stands empty (``KeySlotRule``). It is
  // the row's height whatever stands in it, as the bar's is, so the picture's room is the same for all three. Beside
  // the rail the row comes and goes with Echo's keyboard, on its curve.
  @ViewBuilder private var keyRow: some View {
    if showsSlot {
      KeyRowSlot(
        keys: showsRow ? state.keys : nil,
        watching: deckTakes ? nil : watchingBar,
        strip: strip,
        send: { send(.keys($0)) },
        take: { send(.main(.viewer(.control))) }
      )
      .frame(height: slotHeight)
      .transition(
        stand == nil
          ? AnyTransition(KeyRowEntrance.rising(reduceMotion: reduceMotion))
          : AnyTransition(KeyRowEntrance(travels: !reduceMotion))
      )
    }
  }

  // The keys row's height at the person's text size, which the watching bar and an empty place take too.
  private var slotHeight: CGFloat {
    KeyRowFit.height(key: scaledKey)
  }

  // The watching bar while it stands in the keys row's place: under the bar, not beside the rail, which holds Take
  // Control at its own foot.
  private var watchingBar: WatchingBarState? {
    stand == nil ? state.picture?.watching : nil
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

  // The strip of typed text with no keys row to stand on, as with Never or a hardware keyboard: in the row's empty
  // place where that stands, else as far above Echo's own keyboard, or the room's foot, as it stands above the row,
  // and at Fit where the picture is centred in the room, ``PictureRoom/gap`` under it, as the row stands.
  @ViewBuilder private var loneStrip: some View {
    if !showsRow, let strip {
      strip
        .frame(maxWidth: TypingRowLayout.column)
        .padding(.bottom, keyboardReach + KeyRowLayout.lift)
        .offset(y: -stripRise)
    }
  }

  // How far the strip with no keys row under it rises at Fit: as the row's empty place rises, or to stand a gap under
  // the picture where no place stands.
  private var stripRise: CGFloat {
    guard fitsRoom, restsAtFit else {
      return .zero
    }
    return room.rowRise(display: state.picture?.shape ?? .zero)
  }

  // How much of the room over the row the strip takes while it shows, with the lift under it: none in the row's empty
  // place, which it stands in.
  private var stripRoom: CGFloat {
    state.strip == nil || slotEmpty ? .zero : stripHeight + KeyRowLayout.lift
  }

  // Whether the keys row's place stands with nothing in it.
  private var slotEmpty: Bool {
    showsSlot && !showsRow && (watchingBar == nil || deckTakes)
  }

  // What the page stands on: the lists' ground under a page of lists, the visit's own under a visit.
  private var ground: Color {
    state.stage.isListPage ? Palette.listGround : Palette.page
  }

  // The card's room from the window's sides and bottom: its inset, or the window's safe area where that is more; beside
  // the rail, its room on the page.
  private var cardInsets: EdgeInsets {
    if let stand {
      return EdgeInsets(
        top: stand.picture.minY,
        leading: stand.picture.minX,
        bottom: pageWhole.height - stand.picture.maxY,
        trailing: pageWhole.width - stand.picture.maxX
      )
    }
    return EdgeInsets(
      top: 0,
      leading: max(WindowChrome.cardInset, windowInsets.leading),
      bottom: max(WindowChrome.cardInset, windowInsets.bottom),
      trailing: max(WindowChrome.cardInset, windowInsets.trailing)
    )
  }

  // How far up from the foot of the picture's room Echo's own keyboard reaches, while it is up, with the gap the keys
  // row keeps over a full one.
  private var keyboardReach: CGFloat {
    max(.zero, keyboardRoom - cardInsets.bottom) + MainLayout.rowGap(over: keyboardRoom, row: showsSlot)
  }

  // The picture's room and what stands at its foot, as they lay out: what the window tells of them.
  private var room: PictureRoom {
    PictureRoom(
      whole: wholeRoom,
      row: showsSlot ? slotHeight : nil,
      keyboard: keyboardReach,
      strip: stripRoom,
      rail: stand?.side,
      deck: state.picture?.trackpadRoom ?? false
    )
  }

  // Whether the picture rests at Fit, where the keys row's place stands under it: not once a zoom past Fit has the
  // whole room. Fingers that zoom move only the picture, so the row's place stays where it stands till the zoom comes
  // to rest, and goes to the room's foot, or back under the picture, on the settle's own spring.
  private var restsAtFit: Bool {
    state.picture?.shownHeight == nil
  }

  // Whether the picture's room ends above the keys row: at Fit, and past it where the trackpad stays under the
  // picture; otherwise at 100% it scrolls in the whole room.
  private var fitsRoom: Bool {
    state.picture?.chrome.scale != .actual || state.picture?.zoomedPad != nil
  }

  // Whether the keys row stands at the picture's foot: while it shows, under the bar, and beside the rail while Echo's
  // keyboard is up, which the keys move onto from the rail.
  private var showsRow: Bool {
    state.keys != nil && (stand == nil || keyboardRoom > .zero)
  }

  // Whether the keys row's place shows at the picture's foot, alike watching and controlling a Mac the person may
  // control (``KeySlotRule``).
  private var showsSlot: Bool {
    KeySlotRule.stands(row: showsRow, controllable: controllable, underBar: stand == nil, deck: deckStands)
  }

  // Whether the person may control the visit's Mac: watching it with Take Control at hand, or controlling it, also
  // while control comes back with a paused picture.
  private var controllable: Bool {
    state.picture?.watching != nil || state.picture?.chrome.chosen == .controlling
  }

  // Whether the trackpad under the picture holds Take Control while the person watches, the keys row standing dimmed
  // in its place, so taking control moves nothing. The picture's card takes this same answer for the pad it draws
  // while watching, so Take Control stands in exactly one of the two places.
  private var deckTakes: Bool {
    watchingBar != nil && deckStands
  }

  // Whether the trackpad stands under the picture (``PictureRoom/hasDeck(display:)``). The room is asked with the row's
  // place in it at the row's own height, as the deck stands the same with the row, the bar or nothing in it, from the
  // first frame, and by the shape the room is laid out by, zoomed past Fit as at it.
  private var deckStands: Bool {
    let room = PictureRoom(
      whole: wholeRoom,
      row: slotHeight,
      rail: stand?.side,
      deck: state.picture?.trackpadRoom ?? false
    )
    return room.hasDeck(display: state.picture?.roomShape ?? .zero)
  }

  // Whether the picture's card has risen, its top under the bar.
  private var cardRisen: Bool {
    (state.picture?.lift ?? .zero) > .zero
  }

  private var showsPicture: Bool {
    state.stage == .picture
  }

  // Whether a visit's picture is in sight in a window that fills its screen: the home indicator gives way to it then,
  // and only then, with the status bar where the window's top keeps its room anyway (``StatusBarRule``), and the
  // system's gestures from the top edge too while the person controls the Mac.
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
