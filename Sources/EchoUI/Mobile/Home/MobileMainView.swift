import SwiftUI

/// The window on iOS: the system's split view, with the home in its list and the chosen page or a visit beside it.
/// The picture's card (``PictureCard``) stands under the pages from the start, so its size is known before the first
/// picture comes and doesn't change as the bar shows. In a window that fills its screen a visit has the screen; in a
/// window nothing of the sort is asked, as the system's overlays there include the window's own buttons. A keyboard
/// takes none of the picture's room: the card rises at Fit as the state says. The sheet that scans a Mac's code is up
/// while the state has one, with the front end's camera in it, and a code read and taken is felt once. The home's card
/// of the Mac open here holds the front end's still of the visit's picture. The introduction stands over all of it but
/// the sheets, for a person new to Echo.
public struct MobileMainView<Picture: View, Recorder: View, Camera: View, Live: View>: View {
  // Boxed, as each closure here copies the whole view onto the stack, and the state alone is 12 KB.
  @Boxed var state: MobileMainState
  let send: (MobileEvent) -> Void
  let look: @MainActor () async -> Void
  let picture: Picture
  let recorder: Recorder
  let camera: Camera
  let live: Live
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.horizontalSizeClass) private var widthClass
  @Environment(\.verticalSizeClass) private var heightClass
  @Environment(\.windowFillsScreen) private var fillsScreen
  @Environment(\.keyboardRoom) private var keyboardRoom
  @Environment(\.keyRowPressFeed) private var presses
  @Environment(\.keyRowSlideFeed) private var slides
  @Environment(\.dynamicTypeSize) private var typeSize
  // The page's width, as the bar measures its words again when they change but not when the page's width does.
  @State private var pageWidth: CGFloat = 0
  // The window's own safe area, measured outside the split view so a sidebar shown over the page doesn't change it,
  // and without the keyboard's room.
  @State private var windowInsets = EdgeInsets()
  // The span a fold down through the window takes of its width, while the device is partly open; nil with none.
  @State private var fold: ClosedRange<CGFloat>?
  // What says which of the home and the page is in front and whether the status bar is hidden.
  @State private var turn = PageTurn()
  // The picture's whole room, as it lays out.
  @State private var wholeRoom = CGSize.zero
  // The places where the display divides, in that room's space, while the device is partly open.
  @State private var divisions: [CGRect] = []
  // Whether the command palette is in sight or coming into it, which the keys row makes way for on the same curve.
  @State private var paletteRisen = false
  // The room the page keeps for a keyboard while the command palette is over it; nil while it isn't.
  @State private var paletteKeeps: CGFloat?
  // The strip of typed text's height, as it last laid out.
  @State private var stripHeight: CGFloat = 0
  // Whether the strip held lines kept apart or a note then; nil while none shows.
  @State private var stripNotes: Bool?
  // Whether the files card's place on the picture is at its top, as the stats leave it too little room at the foot.
  @State private var filesAtTop = false
  // The page's whole size, its safe area and the bar's room included, which the rail beside a picture is measured in.
  @State private var pageWhole = CGSize.zero
  // The places the display reserves on that whole page, in its space, as a camera's, which the rails end over.
  @State private var reserved: [CGRect] = []
  // Whether the person brought the list back over a note that takes the window.
  @State private var listOverNote = false
  // Where the bar's saving mark stands in the window, which its card opens from.
  @State private var savingPlace = CGRect.zero
  // A key's height at the person's text size, which the rail's width follows.
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var scaledKey = KeyRowLayout.key

  /// Creates the window's content.
  ///
  /// - Parameters:
  ///   - state: What it draws.
  ///   - send: Receives what the person does.
  ///   - look: Looks for the Macs again as the person pulls their list down, whose spinner stays until it returns.
  ///   - picture: The Mac's picture, shown while the stage has it.
  ///   - recorder: The view that takes the next key typed while Settings waits for a new control shortcut.
  ///   - camera: The camera that reads a Mac's code, shown while the scan sheet is up.
  ///   - live: The small still of the open visit's picture, shown on the home's card of its Mac.
  public init(
    state: MobileMainState,
    send: @escaping (MobileEvent) -> Void,
    look: @escaping @MainActor () async -> Void = {},
    @ViewBuilder picture: () -> Picture,
    @ViewBuilder recorder: () -> Recorder,
    @ViewBuilder camera: () -> Camera,
    @ViewBuilder live: () -> Live
  ) {
    _state = Boxed(wrappedValue: state)
    self.send = send
    self.look = look
    self.picture = picture()
    self.recorder = recorder()
    self.camera = camera()
    self.live = live()
  }

  /// The view's content.
  public var body: some View {
    let layout = layout
    // The page and what stands on it are each drawn apart: drawn inside this body they took 938 KB of the main thread's
    // 1,008 KB in an optimised build, and a tap that went a little deeper stopped the app; apart, 289 KB.
    NavigationSplitView(columnVisibility: columns, preferredCompactColumn: front) {
      HomeList(
        home: state.listHome(oneColumn: oneColumn),
        chosen: state.chosenRow(oneColumn: oneColumn),
        oneColumn: oneColumn,
        overVisit: !state.stage.isListPage,
        inSight: state.listInSight(oneColumn: oneColumn, columns: columnsShown),
        clock: turn.clockRoom(for: asked),
        live: live,
        send: sendFromList,
        look: look
      )
      // A row tapped while another's page is about to come would open over a page that isn't there.
      .allowsHitTesting(waiting != .clockGoing)
      .navigationSplitViewColumnWidth(HomeLayout.listColumn(clear: fold))
    } detail: {
      Apart { page(layout) }
    }
    .onChange(of: oneColumn, initial: true) { _, oneColumn in
      send(.oneColumn(oneColumn))
    }
    .onChange(of: noteTakesWindow) {
      listOverNote = false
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
    .background {
      Color.clear
        .onGeometryChange(for: ClosedRange<CGFloat>?.self) { proxy in
          KeyRowParting.fold(proxy.reserved(divisionsOnly: true), width: proxy.size.width)
        } action: { span in
          fold = span
        }
        .onGeometryChange(for: BarRoom.self) { proxy in
          BarRoom(width: proxy.size.width, reserved: proxy.reserved())
        } action: { room in
          turn.measured(room, for: asked)
        }
        .ignoresSafeArea()
    }
    // Asked of the system from outside the split view: asked from the page inside it, the status bar stays. Only while
    // the window fills its screen: in a window the system's overlays include the window's own buttons, which stay. The
    // status bar hides only where the bar keeps its place without it (``StatusBarRule``), and shows again once no page
    // slides under it, as a page comes once it is gone (``PageTurn``).
    .persistentSystemOverlays(visitHasScreen ? .hidden : .automatic)
    #if os(iOS)
      .statusBarHidden(turn.hides(asked))
      .onChange(of: asked, initial: true) { _, asked in
        turn.follow(asked)
      }
      .task(id: waiting) {
        guard let waiting else {
          return
        }
        let wait = Wait(waiting.limit)
        if await wait.lasts() {
          turn.gaveUp(on: waiting)
        }
      }
      // While controlling, a swipe from the top edge reaches the picture first, as the Mac's menu bar is there; while
      // watching nothing goes to the Mac, and the swipe brings down the iPad's own menu bar. While the room is a
      // trackpad down to its foot, a thumb low on it stays on it too, and going home takes a second swipe.
      .defersSystemGestures(
        on: state.deferredEdges(oneColumn: oneColumn, fillsScreen: fillsScreen, foot: layout.room.foot)
      )
    #endif
    // Under the sheets, as Settings may open over it, and its Other Ways to Add a Device opens the sheet for adding
    // one.
    .modifier(IntroductionPresenting(page: state.introduction, toPicture: showsPicture) { send(.main($0)) })
    .sheet(isPresented: Binding(get: { state.settings != nil }, set: { if !$0 { send(.closeSettings) } })) {
      if let settings = state.settings {
        MobileSettingsView(state: settings, send: { send(MobileEvent($0)) }) {
          recorder
        }
        .modifier(BarOnTop())
        .modifier(StatusBarAsUnder())
        .modifier(SheetPlace { send(.sheetStands($0)) })
        .presentationSizing(.form)
      }
    }
    .modifier(
      PalettePresenting(state: state.palette, risen: $paletteRisen, pageKeyboard: $paletteKeeps) {
        send(.palette($0))
      }
    )
    .sheet(isPresented: Binding(get: { state.scan != nil }, set: { if !$0 { send(.scan(.cancel)) } })) {
      if let scan = state.scan {
        // The window's width, not the sheet's own, which a form makes compact, says which sheet it is.
        ScanSheet(state: scan, rises: oneColumn, send: send) {
          camera
        }
        .modifier(StatusBarAsUnder())
        .modifier(SheetPlace { send(.sheetStands($0)) })
      }
    }
    .environment(\.hidesStatusBar, turn.hides(asked))
  }

  // Where everything of the visit's page stands, worked out once as the body is drawn.
  private var layout: VisitLayout {
    VisitLayout(
      state: state,
      page: pageWhole,
      insets: windowInsets,
      reserved: reserved,
      whole: wholeRoom,
      divisions: divisions,
      key: scaledKey,
      keyboard: paletteKeeps ?? keyboardRoom,
      strip: stripHeight,
      paletteRisen: paletteRisen,
      at: typeSize
    )
  }

  // The page beside the list: the picture's room, the stage's page over it, and the visit's bar, or beside a picture
  // that has the page's whole height, the rail in the bar's place.
  private func page(_ layout: VisitLayout) -> some View {
    ZStack {
      Apart { pictureRoom(layout) }
      Apart { rail(layout) }
      Apart { sides(layout) }
      Apart { stage }
    }
    // Into full screen and out of it the page is laid out at once, as the stage flies the whole of it there.
    .transaction(value: layout.fills) { holds(&$0) }
    // Exactly the room it is offered, never what stands in it: the rail and the picture's room are sized from the
    // page's measure, safe area included, so a page that grew to fit them would measure larger and grow again, without
    // end while a keyboard takes the page's foot, as one does going down as the device turns.
    .frame(minWidth: .zero, maxWidth: .infinity, minHeight: .zero, maxHeight: .infinity)
    .modifier(PageStandsStill(oneColumn: oneColumn, front: turn.front(for: asked)))
    .onAppear { page(inSight: true) }
    .onDisappear { page(inSight: false) }
    .modifier(AllKeysPresenting(list: layout.keys?.allKeys) { send(.keys($0)) })
    .modifier(SavingPresenting(card: state.savingCard, place: savingPlace, send: send))
    // The rails have no mark for the card to stand by, and nothing goes to the Mac while it is open.
    .onChange(of: layout.railsStand) { _, stand in
      if stand, state.savingCard != nil {
        send(.closeSaving)
      }
    }
    .sheet(isPresented: Binding(get: { state.gestures != nil }, set: { if !$0 { send(.closeGestures) } })) {
      if let gestures = state.gestures {
        GestureList(state: gestures, again: { send(.showLesson) }) { send(.closeGestures) }
          .modifier(StatusBarAsUnder())
          .modifier(SheetPlace { send(.sheetStands($0)) })
          .presentationSizing(.form)
      }
    }
    .onChange(of: layout.room, initial: true) { _, room in
      send(.pictureRoom(room))
    }
    .onChange(of: layout.waitingTip) { _, tip in
      send(.keys(.tipWaits(tip != nil)))
    }
    .onChange(of: layout.touchedKeys, initial: true) { _, home in
      presses?.home = home
      slides?.home = home
    }
    .background {
      // Under the keyboard too: its glass shows what stands behind it, which is the window's black otherwise.
      ground
        .onGeometryChange(for: [CGRect].self) { proxy in
          proxy.reserved()
        } action: { places in
          reserved = places
        }
        .ignoresSafeArea()
        // From the lists' ground to a visit's with the page's words, as in the dark the two are plainly apart.
        .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: state.stage.isListPage)
        .modifier(PageStandsStill(oneColumn: oneColumn, front: turn.front(for: asked)))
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
    .navigationBarBackButtonHidden(!state.hasHomeBehind)
    // With the editor's role the system's bar keeps its title at the leading side, in any room.
    .toolbarRole(.editor)
    #if os(iOS)
      .toolbarBackground(Colors.page, for: .navigationBar)
      .toolbarBackgroundVisibility(cardRisen ? .visible : .hidden, for: .navigationBar)
      // Beside a picture at the page's whole height the rail holds what the bar would.
      .toolbarVisibility(layout.railsStand || layout.fills ? .hidden : .automatic, for: .navigationBar)
    #endif
    .toolbar {
      if let bar = state.bar {
        let besideClock = turn.pageRoom(for: asked)
        MobileToolbar(
          bar: bar,
          windowItems: state.windowItems?.laidOut(layout.slot, rail: nil),
          savingPlace: $savingPlace,
          room: besideClock ?? BarRoom(width: pageWidth, reserved: reserved),
          besideClock: besideClock != nil,
          namesMac: state.barNamesMac,
          takeControl: layout.slot.take != nil,
          oneColumn: oneColumn,
          reduceMotion: reduceMotion,
          typeSize: typeSize,
          send: send
        )
      }
    }
  }

  // The picture's room reaches the window's sides and bottom whatever stands over them there, so no system bar that
  // shows over the picture moves it, and keeps clear of the screen's curved corners, its camera and the home indicator,
  // which the window's own safe area holds. The keys row's place is in the room, after the picture to VoiceOver.
  private func pictureRoom(_ layout: VisitLayout) -> some View {
    PictureRoomLayout(rests: layout.restsAtFit, room: layout.room, display: state.picture?.shape) {
      PictureCard(
        state: state.picture,
        room: layout.room,
        besideRail: layout.besideRail,
        slot: layout.slot,
        clear: layout.clear,
        betweenSides: layout.betweenSides,
        statsInset: layout.statsInset,
        statsAside: layout.statsAside,
        sideIsOut: layout.sideIsOut,
        filesOnGround: layout.filesPlace != nil,
        tipCover: layout.tipCover,
        skipLesson: { send(.skipLesson) },
        take: { take(layout.slot) },
        wantSound: { send(.main(.viewer(.wantSound($0)))) },
        fillGlass: { send(.main(.toggleFullScreen)) },
        act: actOnFiles,
        tip: state.keys?.tip,
        talk: state.keys?.talk,
        tipActs: state.keys?.isEnabled ?? false,
        answerTip: { send(.keys($0)) },
        cancelTransfer: { send(.main(.viewer(.cancelTransfer))) },
        filesAtTop: { filesAtTop = $0 }
      ) {
        picture
      }
      // The first picture comes at its own size and place, whatever makes room for it in that step, as the rails or
      // the trackpad under it do: it fades in there and never grows or slides. This holds what is inside it still, the
      // one after the room's motions below holds its place, and the fade between them is let through.
      .transaction(value: showsPicture) { holds(&$0) }
      .transaction(value: layout.slot.stands) { slides(&$0) }
      // It fades in as on the Mac. It goes at once, as the picture of a visit that ended has no place to fade at.
      .animation(showsPicture ? comes : nil) {
        $0.opacity(showsPicture ? 1 : 0)
      }
      .transaction(value: showsPicture) { letsThrough(&$0) }
      .accessibilityHidden(while: !showsPicture)
      keyRow(layout)
        // On its way out too: with no order of its own what leaves is drawn under the picture, and was gone at once.
        .zIndex(1)
        .transaction(value: showsPicture) { letsThrough(&$0) }
    }
    // The picture and the row under it go between the room's top and its middle as one move where the person changes
    // the way they point; watching and controlling move them on that switch's own spring.
    .animation(reduceMotion ? nil : Motion.slide, value: layout.room.deck)
    // The same as a fold across the room comes or goes, or the row leaves it for the room's foot.
    .transaction(value: layout.room.halves) { slides(&$0) }
    .transaction(value: showsPicture) { holds(&$0) }
    // The room the keys row's dial stays inside, under the window's bar.
    .coordinateSpace(KeyRowLayout.room)
    .onGeometryChange(for: CGSize.self) { proxy in
      proxy.size
    } action: { size in
      wholeRoom = size
    }
    .onGeometryChange(for: [CGRect].self) { proxy in
      proxy.reserved(divisionsOnly: true)
    } action: { places in
      divisions = places
    }
    .overlay {
      groundFiles(layout)
    }
    .overlay(alignment: .bottom) {
      loneStrip(layout)
    }
    // The strip of typed text takes its room as it fades in and gives it back as it fades out, on the change's own
    // curve where it comes with one, as Echo's keyboard's.
    .transaction(value: state.strip == nil) { change in
      change.animation = change.animation ?? stripMotion
    }
    .padding(layout.cardInsets)
    .ignoresSafeArea(edges: layout.besideRail ? .all : [.horizontal, .bottom])
  }

  // The rails either side of a picture at the page's whole height, where the page gives the picture more room that
  // way.
  @ViewBuilder
  private func rail(_ layout: VisitLayout) -> some View {
    if layout.railsStand, let stand = layout.stand, let bar = state.bar {
      // Over a clear room the page's size, which the rails, placed in the page's whole size, never make larger.
      Color.clear
        .overlay(alignment: .topLeading) {
          StageRail(
            bar: bar,
            items: state.windowItems?.laidOut(layout.slot, rail: layout.railKeys),
            keys: layout.railKeys,
            watching: layout.slot.take == .rail ? state.picture?.watching : nil,
            side: stand.side,
            width: stand.rail.width,
            height: stand.rails.height,
            panelWidth: stand.picture.width * RailLayout.panelShare,
            picture: stand.picture.offsetBy(dx: -stand.rails.minX, dy: -stand.rails.minY),
            filesTop: filesAtTop ? nil : layout.filesTop,
            send: send
          )
          .coordinateSpace(KeyRowLayout.room)
          .frame(width: stand.rails.width, height: stand.rails.height)
          .offset(x: stand.rails.minX, y: stand.rails.minY)
          // On the curve Echo's keyboard comes and goes on, which the keys row it hands its keys to rides.
          .transaction(value: keyboardRoom > .zero) { change in
            change.animation = reduceMotion ? Motion.reduced : change.animation
          }
        }
        .ignoresSafeArea()
        // They fade in with the first picture they come with, and go as quickly as the bar comes back. With a card open
        // they stand there at once, as the card only moved here from the row in a turn.
        .transition(
          .asymmetric(
            insertion: cardIsOpen
              ? .identity
              : AnyTransition(.opacity)
                .animation(comes),
            removal: AnyTransition(.opacity)
              .animation(Motion.strong(Motion.crossFade))
          )
        )
    }
  }

  // What full screen's sides bring, over the picture.
  @ViewBuilder
  private func sides(_ layout: VisitLayout) -> some View {
    if let fullScreen = state.fullScreen {
      // Over a clear room the page's size, as the rails are.
      Color.clear
        .overlay {
          FullScreenSides(
            state: fullScreen,
            keys: layout.railKeys,
            windows: state.windowItems?.windows,
            watching: state.picture?.watching,
            clear: layout.sidesClear,
            strip: layout.clear.bottom - layout.sidesClear.bottom,
            stripBetween: layout.stripBetween,
            panelWidth: layout.sidesPanel,
            send: send
          )
        }
        .ignoresSafeArea()
        .transition(.opacity)
    }
  }

  // The person's change of the columns in sight is sent; over a note that takes the window it is the window's own, and
  // goes with the note.
  private var columns: Binding<NavigationSplitViewVisibility> {
    Binding(
      get: { columnsShown.visibility },
      set: {
        guard let made = MobileColumns($0, oneColumn: oneColumn) else {
          return
        }
        if noteTakesWindow {
          listOverNote = made == .both
        } else {
          send(.columns(made))
        }
      }
    )
  }

  // The column in front where the window is one column wide; the system's way back to the list is sent.
  private var front: Binding<NavigationSplitViewColumn> {
    let front = turn.front(for: asked)
    return Binding(get: { front.column }, set: { if $0 == .sidebar, front == .page { send(.goBack) } })
  }

  // The stage's page. A visit's note, connecting or a message, is one page whatever it says, so connecting giving way
  // to how it ended, and Try Again, change what it says in place (``VisitNotePage``).
  @ViewBuilder private var stage: some View {
    if let note = state.stage.note {
      VisitNotePage(note: note) { send(.main(.viewer($0))) }
        .transition(PageEntrance.arriving(reduceMotion: reduceMotion))
    }
    switch state.stage {
    case .welcome:
      if state.pageWelcomes(oneColumn: oneColumn) {
        HomeWelcome(home: state.home, send: send, look: look)
          .transition(PageEntrance.arriving(reduceMotion: reduceMotion))
      }
    case .mac(let page):
      PageScroll(alignment: .top, top: HomeLayout.pageTop) {
        HomeMacPage(shown: page, width: pageWidth, send: send)
      }
      .transition(PageEntrance.arriving(reduceMotion: reduceMotion))
    case .add(let page):
      PageScroll(alignment: .top) {
        AddMacPage(page: page, send: send)
      }
      // Pulling the page down looks for the Macs again, as on the home.
      .refreshable { await look() }
      .transition(PageEntrance.arriving(reduceMotion: reduceMotion))
    case .connecting, .message, .picture, .ground:
      EmptyView()
    }
  }

  // The keys row's place, as wide as the picture's room, whose layout stands it (``PictureRoomLayout``): the keys row,
  // with the strip of typed text above it, under the row's tip and More's tray, or while the person watches a Mac they
  // may control, the watching bar in the row's place, which Take Control turns into the row. While they
  // control with the row away, as with a hardware keyboard or Never, or watch with no Take Control at hand, the place
  // stands empty (``KeySlotRule``). It is the row's height whatever stands in it, as the bar's is, so the picture's
  // room is the same for all three. Beside the rail the row comes and goes with Echo's keyboard, on its curve.
  @ViewBuilder
  private func keyRow(_ layout: VisitLayout) -> some View {
    if layout.slot.stands {
      ZStack {
        // With a card open on it, it goes at once as the phone turns to its side, where the rails bring their own.
        // Taken out and not faded, as iOS animates any fade in a turn.
        if !(turnsAside && cardIsOpen) {
          KeyRowSlot(
            keys: layout.slot.row ? layout.keys : nil,
            watching: layout.slot.take == .slot ? state.picture?.watching : nil,
            strip: strip(layout),
            stripWasSaid: state.strip?.said == true,
            stacks: layout.rowStacks,
            crease: layout.room.crease,
            mostKey: layout.mostKey,
            padTalks: layout.padTalks,
            groundTalks: layout.groundTalks,
            pad: layout.cardsPlace,
            send: { send(.keys($0)) },
            take: { take(layout.slot) }
          )
          .environment(\.onPicture, layout.rowOnPicture)
          .environment(\.typingRoom, layout.stripMost)
          .transition(.identity)
        }
      }
      .frame(maxWidth: .infinity)
      .frame(height: layout.slotHeight)
      .padding(.leading, layout.clear.leading)
      .padding(.trailing, layout.clear.trailing)
      .transition(
        layout.besideRail
          ? AnyTransition(KeyRowEntrance(travels: !reduceMotion, givesWay: true))
          : AnyTransition(KeyRowEntrance.rising(reduceMotion: reduceMotion))
      )
    }
  }

  // Takes control as Take Control on the pad or in the keys row's place asks, telling the pad where it has the button's
  // place next.
  private func take(_ slot: KeySlot) {
    send(slot.takesOnPad ? .takeOnPad : .main(.viewer(.control)))
  }

  // The files card on the page's ground, where that has room for it, and the tip about the keys over it. It moves with
  // the keys, the fold and the pad on the change's own curve where it comes with one, else on the slide.
  private func groundFiles(_ layout: VisitLayout) -> some View {
    ZStack {
      if let place = layout.filesPlace {
        GroundCards(
          place: place,
          tip: layout.groundTip,
          tipActs: state.keys?.isEnabled ?? false,
          files: layout.filesGiveWay ? nil : state.picture?.chrome.transfer,
          answerTip: { send(.keys($0)) },
          act: actOnFiles,
          cancel: { send(.main(.viewer(.cancelTransfer))) }
        )
        .transition(.opacity)
      }
    }
    .transaction(value: layout.filesPlace) { slides(&$0) }
  }

  // Whether the phone turned to its side and the page isn't measured there yet: the step in which the row goes.
  private var turnsAside: Bool {
    heightClass == .compact && pageWhole.height > pageWhole.width
  }

  // Whether a card of the keys, Commands or Windows, is open.
  private var cardIsOpen: Bool {
    state.keys?.panel != nil || state.keys?.windows != nil
  }

  // How the first picture comes, and what stands beside it.
  private var comes: Animation {
    reduceMotion ? Motion.reduced : Motion.pictureIn
  }

  // What comes with the first picture is in its place at once.
  private func holds(_ change: inout Transaction) {
    change.pictureHeld = !change.disablesAnimations
    change.animation = nil
    change.disablesAnimations = true
  }

  // Its fade plays, and the keys' beside it, but on a page that stands still whole.
  private func letsThrough(_ change: inout Transaction) {
    if change.pictureHeld {
      change.disablesAnimations = false
    }
  }

  // What moves about the picture's room moves on the change's own curve where it comes with one, as Echo's keyboard's,
  // else on the slide; behind the home, and on a page that slides in over it, it is in its place at once.
  private func slides(_ change: inout Transaction) {
    change.animation = reduceMotion || change.disablesAnimations ? nil : change.animation ?? Motion.slide
  }

  // Does what the files card's button names.
  private func actOnFiles() {
    send(.main(.viewer(state.picture?.chrome.transferAction ?? .bringFiles)))
  }

  // The strip of typed text while it shows, measured for the picture's room, which opens as lines kept apart or a note
  // fade in over the field and closes as they fade out. A line more in the field takes its room at once, so the words
  // typed stay where they are.
  private func strip(_ layout: VisitLayout) -> (some View)? {
    state.strip.map { strip in
      TypingStrip(state: strip) { send(.strip($0)) }
        .onGeometryChange(for: CGFloat.self) { proxy in
          proxy.size.height
        } action: { height in
          withAnimation(stripNotes == strip.showsNotes ? nil : stripMotion) {
            stripHeight = height
          }
          stripNotes = strip.showsNotes
        }
        .onDisappear { stripNotes = nil }
    }
  }

  // The curve the strip's room opens and closes on, as long as its fade.
  private var stripMotion: Animation? {
    reduceMotion ? nil : Motion.strong(Motion.crossFade)
  }

  // The strip of typed text with no keys row to stand on, as with Never or a hardware keyboard: in the row's empty
  // place where that stands, over Take Control where that is in the place, else as far above Echo's own keyboard, or
  // the room's foot, as it stands above the row, and at Fit where the picture is centred in the room,
  // ``PictureRoom/gap`` under it, as the row stands.
  @ViewBuilder
  private func loneStrip(_ layout: VisitLayout) -> some View {
    if !layout.slot.row, let strip = strip(layout) {
      strip
        .environment(
          \.typingRoom,
          min(
            layout.stripMost,
            wholeRoom.height - layout.loneStripFoot - layout.stripRise - KeyRowLayout.panelMargin
          )
        )
        .frame(maxWidth: layout.loneStripSpan.upperBound - layout.loneStripSpan.lowerBound)
        .dynamicTypeSize(...(layout.slot.take == .slot ? KeyRowLayout.largestText : .accessibility5))
        .padding(.bottom, layout.loneStripFoot)
        .offset(y: -layout.stripRise)
        .padding(.leading, layout.loneStripSpan.lowerBound)
        .frame(maxWidth: .infinity, alignment: .leading)
        .opacity(layout.stripGivesWay ? 0 : 1)
        .allowsHitTesting(!layout.stripGivesWay)
        .accessibilityHidden(while: layout.stripGivesWay)
        .animation(Motion.givesWay(layout.stripGivesWay), value: layout.stripGivesWay)
        .transition(Motion.stripComes(said: state.strip?.said == true))
    }
  }

  // What the page stands on: the lists' ground under a page of lists, the visit's own under a visit.
  private var ground: Color {
    state.stage.isListPage ? Colors.listGround : Colors.page
  }

  // Whether the picture's card has risen, its top under the bar.
  private var cardRisen: Bool {
    (state.picture?.lift ?? .zero) > .zero
  }

  private var showsPicture: Bool {
    state.stage == .picture
  }

  // Whether a visit's picture is in sight in a window that fills its screen: the home indicator gives way to it then,
  // and only then, and the system's gestures from the top edge too while the person controls the Mac.
  private var visitHasScreen: Bool {
    state.visitInSight(oneColumn: oneColumn) && fillsScreen
  }

  private func page(inSight: Bool) {
    turn.page(inSight: inSight, for: asked)
    send(.pageInSight(inSight))
  }

  // What is asked of the window, which its turn goes by.
  private var asked: PageTurn.Asked {
    PageTurn.Asked(oneColumn: oneColumn, front: state.front, hides: hidesStatusBar)
  }

  // What the page or the clock waits for; nil for nothing.
  private var waiting: PageTurn.Waiting? {
    turn.waiting(for: asked)
  }

  // Whether the visit hides the status bar, from connecting on. The window's top says so only while it shows.
  private var hidesStatusBar: Bool {
    StatusBarRule.hides(
      visit: state.visitPageInSight(oneColumn: oneColumn),
      fillsScreen: fillsScreen,
      top: windowInsets.top,
      hidden: turn.isHidden
    ) || state.fullScreen != nil && fillsScreen
  }

  private var noteTakesWindow: Bool {
    state.noteTakesWindow(oneColumn: oneColumn, lowRoom: lowRoom)
  }

  private var columnsShown: MobileColumns {
    state.columnsShown(noteTakesWindow: noteTakesWindow, listOverNote: listOverNote)
  }

  // A list brought back over a note goes as the person chooses a page in it.
  private func sendFromList(_ event: MobileEvent) {
    if event.showsPage {
      listOverNote = false
    }
    send(event)
  }

  // As low as a phone held sideways.
  private var lowRoom: Bool {
    heightClass == .compact
  }

  // The split view's own measure: one column wide, it shows the list or the page.
  private var oneColumn: Bool {
    widthClass == .compact
  }
}

#if DEBUG
  @MainActor private func mobileWindows() -> some View {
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

  #Preview("Every state") {
    mobileWindows()
  }

  #Preview("Every state, dark") {
    mobileWindows()
      .preferredColorScheme(.dark)
  }
#endif
