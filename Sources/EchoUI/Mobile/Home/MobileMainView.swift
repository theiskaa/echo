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
  let state: MobileMainState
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
  // Whether the status bar is hidden, by ``StatusBarRule``'s last answer, which its next one starts from.
  @State private var statusBarHidden = false
  // The picture's whole room, as it lays out.
  @State private var wholeRoom = CGSize.zero
  // The places where the display divides, in that room's space, while the device is partly open.
  @State private var divisions: [CGRect] = []
  // Whether the command palette is in sight or coming into it, which the keys row makes way for on the same curve.
  @State private var paletteRisen = false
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
    self.state = state
    self.send = send
    self.look = look
    self.picture = picture()
    self.recorder = recorder()
    self.camera = camera()
    self.live = live()
  }

  /// The view's content.
  public var body: some View {
    NavigationSplitView(columnVisibility: columns, preferredCompactColumn: front) {
      HomeList(
        home: state.listHome(oneColumn: oneColumn, lowRoom: lowRoom),
        chosen: state.chosenRow(oneColumn: oneColumn),
        oneColumn: oneColumn,
        overVisit: !state.stage.isListPage,
        inSight: state.listInSight(oneColumn: oneColumn),
        live: live,
        send: send,
        look: look
      )
      .navigationSplitViewColumnWidth(HomeLayout.listColumn)
    } detail: {
      page
    }
    .onChange(of: oneColumn, initial: true) { _, oneColumn in
      send(.oneColumn(oneColumn))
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
    // status bar hides only where the bar keeps its place without it (``StatusBarRule``).
    .persistentSystemOverlays(visitHasScreen ? .hidden : .automatic)
    #if os(iOS)
      .statusBarHidden(statusBarHidden)
      .onChange(of: hidesStatusBar) { _, hides in
        statusBarHidden = hides
      }
      // While controlling, a swipe from the top edge reaches the picture first, as the Mac's menu bar is there; while
      // watching nothing goes to the Mac, and the swipe brings down the iPad's own menu bar. While the room is a
      // trackpad down to its foot, a thumb low on it stays on it too, and going home takes a second swipe.
      .defersSystemGestures(
        on: state.deferredEdges(oneColumn: oneColumn, fillsScreen: fillsScreen, foot: room.foot)
      )
    #endif
    // Under the sheets, as Settings may open over it, and its Other Ways to Add a Mac opens the sheet for adding one.
    .modifier(IntroductionPresenting(page: state.introduction, toPicture: showsPicture) { send(.main($0)) })
    .sheet(isPresented: Binding(get: { state.settings != nil }, set: { if !$0 { send(.closeSettings) } })) {
      if let settings = state.settings {
        MobileSettingsView(state: settings, send: { send(MobileEvent($0)) }) {
          recorder
        }
        .modifier(BarOnTop())
        .presentationSizing(.form)
      }
    }
    .modifier(PalettePresenting(state: state.palette, risen: $paletteRisen) { send(.palette($0)) })
    .sheet(isPresented: Binding(get: { state.scan != nil }, set: { if !$0 { send(.scan(.cancel)) } })) {
      if let scan = state.scan {
        // The window's width, not the sheet's own, which a form makes compact, says which sheet it is.
        ScanSheet(state: scan, rises: oneColumn, send: send) {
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
    .modifier(PageStandsStill(oneColumn: oneColumn, front: state.front))
    .onAppear { send(.pageInSight(true)) }
    .onDisappear { send(.pageInSight(false)) }
    .modifier(AllKeysPresenting(list: keys?.allKeys) { send(.keys($0)) })
    .sheet(isPresented: Binding(get: { state.gestures != nil }, set: { if !$0 { send(.closeGestures) } })) {
      if let gestures = state.gestures {
        GestureList(state: gestures, again: { send(.showLesson) }) { send(.closeGestures) }
          .presentationSizing(.form)
      }
    }
    .onChange(of: room, initial: true) { _, room in
      send(.pictureRoom(room))
    }
    .onChange(of: slot.keys, initial: true) { _, home in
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
        .modifier(PageStandsStill(oneColumn: oneColumn, front: state.front))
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
      .toolbarVisibility(showsPicture && stand != nil ? .hidden : .automatic, for: .navigationBar)
    #endif
    .toolbar {
      if let bar = state.bar {
        MobileToolbar(
          bar: bar,
          windowItems: state.windowItems?.laidOut(slot, rail: nil),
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
    PictureRoomLayout(rests: restsAtFit, room: room, display: state.picture?.shape) {
      PictureCard(
        state: state.picture,
        room: room,
        besideRail: stand != nil,
        slot: slot,
        filesOnGround: filesPlace != nil,
        skipLesson: { send(.skipLesson) },
        take: take,
        wantSound: { send(.main(.viewer(.wantSound($0)))) },
        act: actOnFiles,
        tip: state.keys?.tip,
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
      .transaction(value: slot.stands) { slides(&$0) }
      // It fades in as on the Mac. It goes at once, as the picture of a visit that ended has no place to fade at.
      .animation(showsPicture ? comes : nil) {
        $0.opacity(showsPicture ? 1 : 0)
      }
      .transaction(value: showsPicture) { letsThrough(&$0) }
      .accessibilityHidden(while: !showsPicture)
      keyRow
        .transaction(value: showsPicture) { letsThrough(&$0) }
    }
    // The picture and the row under it go between the room's top and its middle as one move where the person changes
    // the way they point; watching and controlling move them on that switch's own spring.
    .animation(reduceMotion ? nil : Motion.slide, value: room.deck)
    // The same as a fold across the room comes or goes, or the row leaves it for the room's foot.
    .transaction(value: room.halves) { slides(&$0) }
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
      groundFiles
    }
    .overlay(alignment: .bottom) {
      loneStrip
    }
    // The strip of typed text takes its room as it fades in and gives it back as it fades out, on the change's own
    // curve where it comes with one, as Echo's keyboard's.
    .transaction(value: state.strip == nil) { change in
      change.animation = change.animation ?? stripMotion
    }
    .padding(cardInsets)
    .ignoresSafeArea(edges: stand == nil ? [.horizontal, .bottom] : .all)
  }

  // The rails either side of a picture at the page's whole height, where the page gives the picture more room that
  // way.
  @ViewBuilder private var rail: some View {
    if showsPicture, let stand, let bar = state.bar {
      // Over a clear room the page's size, which the rails, placed in the page's whole size, never make larger.
      Color.clear
        .overlay(alignment: .topLeading) {
          StageRail(
            bar: bar,
            items: state.windowItems?.laidOut(slot, rail: railKeys),
            keys: railKeys,
            watching: slot.take == .rail ? state.picture?.watching : nil,
            side: stand.side,
            width: stand.rail.width,
            height: stand.rails.height,
            panelWidth: stand.picture.width * RailLayout.panelShare,
            filesTop: filesTop(stand),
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
        // They fade in with the first picture they come with, and go as quickly as the bar comes back.
        .transition(
          .asymmetric(
            insertion: AnyTransition(.opacity)
              .animation(comes),
            removal: AnyTransition(.opacity)
              .animation(Motion.strong(Motion.crossFade))
          )
        )
    }
  }

  // Where the picture and the rails stand where the page gives the picture more room between them than under the bar,
  // with the keys row at its foot (``StageStand``); nil while they stand under the bar, and while there is no visit.
  // It holds from the visit's start, before its first picture, so that picture comes at its own size: the rails come,
  // and the bar goes, only with it.
  private var stand: StageStand? {
    guard state.bar != nil else {
      return nil
    }
    return StageStand.rail(
      page: pageWhole,
      insets: windowInsets,
      reserved: reserved,
      key: scaledKey,
      row: KeyRowFit.height(key: scaledKey),
      leftHanded: state.picture?.padPlaces.leftHanded ?? false
    )
  }

  // How far down the rails the files card's place at the picture's foot begins; nil while it is at the picture's top.
  private func filesTop(_ stand: StageStand) -> CGFloat? {
    filesAtTop ? nil : stand.filesTop(display: state.picture?.shape, rests: restsAtFit, key: scaledKey)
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
      VisitNotePage(note: note) { send(.main(.viewer($0))) }
        .transition(PageEntrance.arriving(reduceMotion: reduceMotion))
    }
    switch state.stage {
    case .welcome:
      if state.pageWelcomes(oneColumn: oneColumn, lowRoom: lowRoom) {
        HomeWelcome(home: state.home, send: send, look: look)
          .transition(PageEntrance.arriving(reduceMotion: reduceMotion))
      }
    case .mac(let page):
      PageScroll(alignment: .top, inset: HomeLayout.inset, top: HomeLayout.pageTop) {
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
  @ViewBuilder private var keyRow: some View {
    if slot.stands {
      KeyRowSlot(
        keys: slot.row ? keys : nil,
        watching: slot.take == .slot ? state.picture?.watching : nil,
        strip: strip,
        stacks: rowStacks,
        send: { send(.keys($0)) },
        take: take
      )
      .frame(height: slotHeight)
      .transition(
        stand == nil
          ? AnyTransition(KeyRowEntrance.rising(reduceMotion: reduceMotion))
          : AnyTransition(KeyRowEntrance(travels: !reduceMotion))
      )
    }
  }

  // Takes control as Take Control on the pad or in the keys row's place asks, telling the pad where it has the button's
  // place next.
  private func take() {
    send(slot.takesOnPad ? .takeOnPad : .main(.viewer(.control)))
  }

  // The keys as the rail beside the picture has them: none while Echo's keyboard has them at the picture's foot.
  private var railKeys: KeyRowState? {
    slot.row ? nil : keys
  }

  // The keys row while it shows: not once the command palette comes, as it holds the picture's input, so the row goes
  // as the palette and its keyboard come, on their curve. Its tip goes to the pad where that holds the visit's notes,
  // and to the ground under the row where that has the room.
  private var keys: KeyRowState? {
    guard !paletteRisen, var keys = state.keys else {
      return nil
    }
    if padCards.notes || groundTip != nil {
      keys.tip = nil
    }
    return keys
  }

  // The tip about the keys while the page's ground holds it under the row; nil elsewhere.
  private var groundTip: KeyRowTip? {
    let holds = slot.row && filesPlace?.holdsTip(at: typeSize) == true
    return holds ? state.keys?.tip : nil
  }

  // Which of the visit's cards the pad under the picture holds (``PadCards``), by the pad as the picture's card draws
  // it.
  private var padCards: PadCards {
    guard let picture = state.picture else {
      return PadCards()
    }
    let size = room.fitting
    let split = CardSplit.card(size, room: room, besideRail: stand != nil, state: picture)
    let pad = split.drawnPad(in: size, lift: picture.lift, watched: slot.watchedPad)
    return PadCards.on(pad, state: picture, at: typeSize)
  }

  // The files card on the page's ground, where that has room for it, and the tip about the keys over it. It moves with
  // the keys, the fold and the pad on the change's own curve where it comes with one, else on the slide.
  private var groundFiles: some View {
    ZStack {
      if let place = filesPlace {
        GroundCards(
          place: place,
          tip: groundTip,
          tipActs: state.keys?.isEnabled ?? false,
          files: state.picture?.chrome.transfer,
          answerTip: { send(.keys($0)) },
          act: actOnFiles,
          cancel: { send(.main(.viewer(.cancelTransfer))) }
        )
        .transition(.opacity)
      }
    }
    .transaction(value: filesPlace) { slides(&$0) }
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

  // Where the files card stands on the page's ground, beside or under the keys row's place (``GroundCardPlace``); nil
  // where the pad holds it or the ground has no room for it, and while no picture shows.
  private var filesPlace: GroundCardPlace? {
    guard showsPicture, stand == nil, !padCards.files else {
      return nil
    }
    return GroundCardPlace.place(
      in: room,
      display: state.picture?.shape ?? .zero,
      rests: restsAtFit,
      keys: rowSpan,
      fold: foldDown,
      at: typeSize,
      key: scaledKey,
      margin: cardInsets.bottom
    )
  }

  // What stands in the keys row's place, across the room: the row, also while it makes way for the command palette, so
  // the card stays where it is; the watching bar; or the strip of typed text.
  private var rowSpan: ClosedRange<CGFloat>? {
    let makesWay = paletteRisen && state.keys != nil
    guard !slot.row, !makesWay, slot.take != .slot else {
      return cardsSpan
    }
    return state.strip == nil ? nil : loneStripSpan
  }

  // Does what the files card's button names.
  private func actOnFiles() {
    send(.main(.viewer(state.picture?.chrome.transferAction ?? .bringFiles)))
  }

  // The height of the keys row's place as it stands now, on its one line or its two.
  private var slotHeight: CGFloat {
    rowLayout(stacks: rowStacks).height
  }

  // Whether the keys row may take two lines now: not while a keyboard takes the room.
  private var rowStacks: Bool {
    stand == nil && keyboardRoom == .zero
  }

  // How the row's cards lay out in the picture's room, by the person's cards alone, so its place is as tall with the
  // row, the watching bar or nothing in it.
  private func rowLayout(stacks: Bool) -> KeyRowFit.Layout {
    let cards = state.picture?.rowCards ?? KeyRowCards(left: [], middle: [], right: [])
    return KeyRowFit.layout(width: wholeRoom.width, key: scaledKey, cards: cards, stacks: stacks)
  }

  // The strip of typed text while it shows, measured for the picture's room, which opens as lines kept apart or a note
  // fade in over the field and closes as they fade out. A line more in the field takes its room at once, so the words
  // typed stay where they are.
  private var strip: (some View)? {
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
  @ViewBuilder private var loneStrip: some View {
    if !slot.row, let strip {
      strip
        .frame(maxWidth: loneStripSpan.upperBound - loneStripSpan.lowerBound)
        .dynamicTypeSize(...(slot.take == .slot ? KeyRowLayout.largestText : .accessibility5))
        .padding(.bottom, keyboardReach + (slot.take == .slot ? slotHeight : .zero) + KeyRowLayout.lift)
        .offset(y: -stripRise)
        .padding(.leading, loneStripSpan.lowerBound)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
  }

  // Where it stands across the room: over Take Control as over the row's cards, which come there, so taking control
  // moves nothing of it; with nothing under it, in its own column.
  private var loneStripSpan: ClosedRange<CGFloat> {
    slot.take == .slot ? cardsSpan : TypingRowLayout.column(in: wholeRoom.width)
  }

  // Where the keys row's cards stand across the room, and the watching bar in their place.
  private var cardsSpan: ClosedRange<CGFloat> {
    KeyRowParting.span(rowLayout(stacks: rowStacks), in: wholeRoom.width, fold: foldDown)
  }

  // The span of the picture's room a fold down through it takes, while the device is partly open.
  private var foldDown: ClosedRange<CGFloat>? {
    KeyRowParting.fold(divisions, width: wholeRoom.width)
  }

  // How far the strip with no keys row under it rises at Fit: as the row's empty place rises, or to stand a gap under
  // the picture where no place stands.
  private var stripRise: CGFloat {
    guard restsAtFit || room.rowTop != nil else {
      return .zero
    }
    return room.rowRise(display: state.picture?.shape ?? .zero)
  }

  // How much of the room over the row the strip takes while it shows, with the lift under it: none in the row's empty
  // place, which it stands in, but where a fold runs across the room, as the strip takes that place down to the room's
  // foot, where it has the room to grow clear of the crease.
  private var stripRoom: CGFloat {
    let stands = slot.stripOver || foldAcross != nil
    return state.strip != nil && stands ? stripHeight + KeyRowLayout.lift : .zero
  }

  // What the page stands on: the lists' ground under a page of lists, the visit's own under a visit.
  private var ground: Color {
    state.stage.isListPage ? Colors.listGround : Colors.page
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
    max(.zero, keyboardRoom - cardInsets.bottom) + MainLayout.rowGap(over: keyboardRoom, row: slot.stands)
  }

  // The picture's room and what stands at its foot, as they lay out: what the window tells of them.
  private var room: PictureRoom {
    PictureRoom(
      whole: wholeRoom,
      row: slot.stands ? slotHeight : nil,
      rowAtRest: rowLayout(stacks: stand == nil).height,
      keyboard: keyboardReach,
      strip: stripRoom,
      rail: stand?.side,
      deck: state.picture?.trackpadRoom ?? false,
      fold: foldAcross
    )
  }

  // The span of the picture's room a fold across it takes, while the device is partly open.
  private var foldAcross: ClosedRange<CGFloat>? {
    PictureRoom.fold(divisions, height: wholeRoom.height)
  }

  // Whether the picture rests at Fit (``MobilePictureState/restsAtFit``); the row's place goes to the room's foot, or
  // back under the picture, on the settle's own spring.
  private var restsAtFit: Bool {
    state.picture?.restsAtFit ?? true
  }

  // Where Take Control, the keys row and the strip stand at the picture's foot (``KeySlotRule``): the row beside the
  // rail only while Echo's keyboard brings it to the foot, the place under the bar whatever stands in it, and Take
  // Control in exactly one place: the keys row's, the trackpad under the picture, or the rail.
  private var slot: KeySlot {
    let watching = state.picture?.watching
    return KeySlotRule.slot(
      keys: watching?.row ?? (!paletteRisen && state.keys != nil),
      watching: watching != nil,
      underBar: stand == nil,
      keyboardUp: keyboardRoom > .zero,
      deck: deckStands
    )
  }

  // Whether the trackpad stands under the picture (``PictureRoom/hasDeck(display:)``). The room is asked with the row's
  // place in it at the row's own height, as the deck stands the same with the row, the bar or nothing in it, from the
  // first frame, and by the shape the room is laid out by, zoomed past Fit as at it.
  private var deckStands: Bool {
    let room = PictureRoom(
      whole: wholeRoom,
      row: rowLayout(stacks: stand == nil).height,
      rail: stand?.side,
      deck: state.picture?.trackpadRoom ?? false,
      fold: foldAcross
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
  // and only then, with the status bar where the bar keeps its place without it (``StatusBarRule``), and the
  // system's gestures from the top edge too while the person controls the Mac.
  private var visitHasScreen: Bool {
    state.visitInSight(oneColumn: oneColumn) && fillsScreen
  }

  // Whether the visit hides the status bar: the window's top says so only while the status bar shows.
  private var hidesStatusBar: Bool {
    StatusBarRule.hides(
      visit: state.visitInSight(oneColumn: oneColumn),
      fillsScreen: fillsScreen,
      top: windowInsets.top,
      hidden: statusBarHidden
    )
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
