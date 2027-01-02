import SwiftUI

/// The home on iOS, in the split view's list: Echo's mark beside its name as the bar's title at its leading end, in
/// line with the cards' content, and the gear that opens Settings at its trailing end; a card first, of the Mac a visit
/// is open to under "Open now", or else of the Mac opened last, with Watch and Control; under it that Local Network is
/// off for Echo, where that may keep a Mac away; the other paired Macs under "Other Devices"; the Macs found nearby
/// under "Nearby"; and the scan button floating at the foot of the list at its trailing side, clear of any fold or
/// camera the display reserves there, the list scrolling under it and ending above it, or, where text is at an
/// accessibility size, at the list's end; with no Mac what there is to do stands across that foot, or on the page
/// beside the list, which then only says what it will hold. In a low room, as on a phone held sideways, and in any the
/// list outgrows, the scan button stands in the bar beside Settings instead, where it is over no Mac, and the two end
/// where the cards do. In a wide list the card takes the leading half and the other Macs the trailing half. A tap on a
/// row does what its end shows, at any width, and a paired Mac's info button shows its page. One column wide the rows
/// share a card and the home stands on the ground of a page of lists; with room for the list and the page each row
/// stands alone, drawn chosen while its page shows beside, on the system's glass, or over a visit on a plain ground of
/// its own. A paired Mac's row or card, held, and the card's menu button open its menu, a row or card lifting into it
/// in its own rounded shape: Rename… opens the Mac's own editor of its name and icon, Details shows its page, and
/// Forget asks first, as on its page; VoiceOver has the three as the row's actions. Pulling the list down looks for the
/// Macs again. It says whether the open Mac's card is in sight, as it comes on screen and as it goes: while the list
/// is, and the card is scrolled into it.
struct HomeList<Live: View>: View {
  let home: HomeState
  /// The row drawn chosen, whose page shows beside the list.
  let chosen: SidebarItem?
  /// Whether the window is one column wide, the list alone in front of the pages.
  let oneColumn: Bool
  /// Whether a visit stands beside the list, its picture partly under it.
  let overVisit: Bool
  /// Whether the list is in sight.
  let inSight: Bool
  /// The room of a clock that shares the bar's row (``PageTurn/clockRoom(for:)``); nil where none does.
  var clock: PageTurn.ClockRoom?
  /// The still of the open visit's picture, for its card.
  let live: Live
  /// Whether the person brought the list back over a note that takes the window.
  @Binding var listOverNote: Bool
  let send: (MobileEvent) -> Void
  /// Looks for the Macs again as the list is pulled down, whose spinner stays until it returns.
  var look: @MainActor () async -> Void = {}
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.dynamicTypeSize) private var textSize
  @Environment(\.verticalSizeClass) private var verticalSizeClass
  @Environment(\.splashLandings) private var landings
  // Add a Device's side, as it grows with text, for keeping it clear of what the display reserves.
  @ScaledMetric(relativeTo: .title) private var addSide = HomeLayout.addButton
  @ScaledMetric(relativeTo: .body) private var waitsWidth = HomeLayout.waitsWidth
  // Forget once tapped in a Mac's menu, while its question is up.
  @State private var forgetting: MacForgetState?
  // Whether the open Mac's card is scrolled into the list's sight.
  @State private var cardScrolledIn = false
  // How tall what stands at the list's foot is, its room round it included.
  @State private var footHeight: CGFloat = 0
  // Where the list's column and the bar's place for the lockup start across the window.
  @State private var columnLeading: CGFloat = 0
  @State private var lockupLeading: CGFloat = 0
  // Where the list's column and the window end across the window.
  @State private var columnTrailing: CGFloat = 0
  @State private var windowTrailing: CGFloat = 0
  // How tall the list and its room are, as they last laid out.
  @State private var listHeight: CGFloat = 0
  @State private var roomHeight: CGFloat = 0

  var body: some View {
    GeometryReader { room in
      ScrollView {
        VStack(alignment: .leading, spacing: HomeLayout.sectionGap) {
          if beside(in: room.size) {
            HStack(alignment: .top, spacing: HomeLayout.besideGap(clear: room.reserved(divisionsOnly: true))) {
              VStack(alignment: .leading, spacing: HomeLayout.sectionGap) {
                card
                localNetwork
              }
              .frame(maxWidth: .infinity)
              VStack(alignment: .leading, spacing: HomeLayout.sectionGap) {
                others
                nearby
              }
              .frame(maxWidth: .infinity)
            }
          } else {
            card
            localNetwork
            others
          }
          if let waits = home.waits {
            Text(waits)
              .font(Typography.body)
              .foregroundStyle(Colors.secondaryLabel)
              .multilineTextAlignment(.center)
              .frame(maxWidth: waitsWidth)
              .frame(maxWidth: .infinity)
          }
          if let empty = home.empty {
            HomeEmpty(
              empty: empty,
              beside: besideActions(in: room.size),
              looking: home.looking,
              holdsLooking: home.nearby.isEmpty,
              send: tell
            ) {
              nearby
            }
            .frame(minHeight: home.nearby.isEmpty ? emptyHeight(in: room.size) : 0)
          }
          if !beside(in: room.size), home.empty == nil {
            nearby
          }
          if let add = home.add, !home.addLabelled, addEndsList {
            addButton(add)
              .frame(maxWidth: .infinity, alignment: .trailing)
          }
        }
        .frame(maxWidth: column(in: room.size), alignment: .leading)
        .onGeometryChange(for: CGFloat.self) { proxy in
          proxy.frame(in: .global).minX
        } action: { leading in
          columnLeading = leading
        }
        .onGeometryChange(for: CGFloat.self) { proxy in
          proxy.frame(in: .global).maxX
        } action: { trailing in
          columnTrailing = trailing
        }
        .onGeometryChange(for: CGFloat.self) { proxy in
          proxy.size.height
        } action: { height in
          // The floating scan button and the bar's give way to each other as the list comes to outgrow its room or to
          // fit it again; as it is first measured the one that belongs there stands at once.
          withAnimation(listHeight == .zero ? nil : (reduceMotion ? Motion.reduced : Motion.stateChange)) {
            listHeight = height
          }
        }
        .padding(.horizontal, HomeLayout.inset)
        .padding(.vertical, HomeLayout.listPadding)
        .frame(
          maxWidth: .infinity,
          minHeight: emptyHeight(in: room.size) + HomeLayout.listPadding * 2,
          alignment: home.waits != nil || home.empty != nil && home.nearby.isEmpty ? .center : .top
        )
        .animation(reduceMotion ? Motion.reduced : Motion.slide, value: home.openNow?.id)
        .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: home.openNow?.leave)
        .animation(reduceMotion ? Motion.reduced : Motion.slide, value: home.macs.map(\.choiceID))
        .animation(reduceMotion ? Motion.reduced : Motion.slide, value: home.last?.id)
        // The card growing or shrinking at its foot, on its own move (``LastMacCard``), so the rows under it move with
        // it.
        .animation(reduceMotion ? Motion.reduced : Motion.stateChange, value: home.last)
        .animation(
          reduceMotion ? Motion.reduced : Motion.stateChange,
          value: [home.localNetwork, home.empty?.localNetwork]
        )
        .animation(reduceMotion ? Motion.reduced : Motion.slide, value: home.nearby.map(\.choiceID))
      }
      // A home a page slides off stands as it is now, with none of it still changing from what the page hid.
      .transaction(value: inSight) { change in
        change.animation = nil
        change.disablesAnimations = true
      }
      .refreshable { await look() }
      .safeAreaInset(edge: .bottom, alignment: .trailing, spacing: HomeLayout.addGap) {
        foot(in: room)
          .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.height
          } action: { height in
            footHeight = height
          }
      }
    }
    // One column wide a Mac's name is typed in a sheet, so no keyboard makes room here: one that goes with a page as it
    // slides off would bring the scan button down into its place.
    .ignoresSafeArea(oneColumn ? .keyboard : [], edges: .bottom)
    .onGeometryChange(for: CGFloat.self) { proxy in
      proxy.frame(in: .global).maxX + proxy.safeAreaInsets.trailing
    } action: { trailing in
      windowTrailing = trailing
    }
    .background {
      // Measured from inside the room a keyboard is left out of, so one that comes up over the home, as for a Mac's
      // name, never counts as a list that outgrew its room.
      Color.clear
        .onGeometryChange(for: CGFloat.self) { proxy in
          proxy.size.height
        } action: { height in
          roomHeight = height
        }
        .ignoresSafeArea(.keyboard)
    }
    .background {
      ground
        .ignoresSafeArea()
    }
    .forgetQuestion($forgetting) { tell(.settings($0)) }
    .onChange(of: inSight && home.openNow != nil && cardScrolledIn, initial: true) { _, cardInSight in
      tell(.cardInSight(cardInSight))
    }
    // The title stays for VoiceOver and the app switcher; the bar shows the lockup in its place.
    .navigationTitle(home.title)
    .toolbarTitleDisplayMode(.inline)
    // With the editor's role the system's bar keeps the title's place at its leading side, in any room.
    .toolbarRole(.editor)
    .toolbar {
      ToolbarItem(placement: .principal) {
        if let clock {
          HomeBarRow(
            clock: clock,
            add: addInBar ? addAction : nil,
            settings: home.settings,
            send: tell
          ) {
            lockup
          }
        } else {
          lockup
        }
      }
      // In a low room, and in one the list outgrows, the bar's trailing end is the home's own: the scan button beside
      // Settings, each a round button of its own, the two ending where the list's column does. Elsewhere Settings is
      // the bar's own button, but beside a clock, where it stands in one item with the lockup (``HomeBarRow``).
      if clock == nil, addInBar {
        ToolbarItem(placement: .primaryAction) {
          HomeBarButtons(add: addAction, settings: home.settings, send: tell)
            // Drawn further in and never laid out there: an inset that moved the bar's place would move what it is
            // measured from.
            .visualEffect { [columnTrailing, barRoom] buttons, place in
              let end = place.frame(in: .global).maxX
              return
                buttons
                .offset(x: -HomeLayout.barInset(column: columnTrailing, place: end, room: barRoom))
            }
            // The room they are drawn into, so they take a touch there.
            .padding(.leading, barRoom)
        }
        .sharedBackgroundVisibility(.hidden)
      } else if clock == nil {
        ToolbarItem(placement: .primaryAction) {
          Button(home.settings, systemImage: HomeBarButtons.settingsSymbol) { tell(.openSettings) }
        }
      }
    }
  }

  // Sends what the person does on. A list brought back over a note goes as they choose a page in it.
  private func tell(_ event: MobileEvent) {
    if event.showsPage {
      listOverNote = false
    }
    send(event)
  }

  // What the list stands on: the ground of a page of lists one column wide, a plain one over a visit, and the system's
  // glass beside any other page.
  private var ground: Color {
    if oneColumn {
      return Colors.listGround
    }
    return overVisit ? Colors.sidebar : .clear
  }

  // What its card and the note under it are drawn on: the lists' card one column wide. Beside a page that colour is the
  // list's own ground's in dark, so there the card is a lift above it, as a card on a visit's page is.
  private var cardGround: Color {
    oneColumn ? Colors.listCard : Colors.visitCard
  }

  // The card first: the Mac open here, or else the Mac opened last.
  @ViewBuilder private var card: some View {
    if home.openNow != nil {
      openNow
    } else if let last = home.last {
      HomeSection(heading: last.heading) {
        LastMacCard(card: last, ground: cardGround) {
          menu(for: last.id, details: true)
        } send: { event in
          tell(event)
        }
        .menuLift(corner: HomeLayout.cardCorner)
        .contextMenu { menu(for: last.id, details: true) }
        .accessibilityActions {
          // With its menu's button gone, the menu is the card's actions, as a row's is.
          if last.isQuiet {
            menu(for: last.id, details: true)
          }
        }
        .macEditor(home.editor, for: .mac(last.id), at: .onRow, arrowEdge: .leading, oneColumn: oneColumn) {
          tell(.settings(.editor($0)))
        }
      }
      .transition(entrance)
    }
  }

  // That Local Network is off for Echo, under the card, whose Mac or others it may keep away.
  @ViewBuilder private var localNetwork: some View {
    if let note = home.localNetwork {
      LocalNetworkNote(note: note, ground: cardGround, send: tell)
        .transition(.opacity)
    }
  }

  // The other paired Macs, under their heading after a card.
  @ViewBuilder private var others: some View {
    if !home.macs.isEmpty {
      HomeSection(heading: home.heading) {
        rows(home.macs)
      }
    }
  }

  // The Macs found nearby and never paired, under their heading.
  @ViewBuilder private var nearby: some View {
    if !home.nearby.isEmpty {
      HomeSection(heading: home.nearbyHeading) {
        rows(home.nearby)
      }
    }
  }

  // The Mac open here in its card, under its heading: its tap goes back to the visit, and it has a paired Mac's menu.
  @ViewBuilder private var openNow: some View {
    if let open = home.openNow {
      HomeSection(heading: open.heading, action: leave(open)) {
        OpenNowCard(card: open, ground: cardGround, live: live) { tell(.showVisit) }
          .onScrollVisibilityChange { cardScrolledIn = $0 }
          .menuLift(corner: Radius.group)
          .contextMenu { menu(for: open.id, details: false) }
          .accessibilityActions { menu(for: open.id, details: false) }
          .macEditor(home.editor, for: .mac(open.id), at: .onRow, arrowEdge: .leading, oneColumn: oneColumn) {
            tell(.settings(.editor($0)))
          }
      }
      .transition(entrance)
    }
  }

  // What leaves the Mac open here, at the end of its card's heading, so the card is one large button that shows the
  // visit.
  private func leave(_ open: OpenNowState) -> FormAction? {
    open.leave.map { words in
      FormAction(title: words, spoken: open.leaveSpoken) { tell(.main(.viewer(.leave))) }
    }
  }

  // Echo's mark and name in the bar, standing in as far as the list's column does, so the two line up in any room.
  private var lockup: some View {
    HomeLockup(name: home.title, isInSight: inSight, landings: landings)
      .dynamicTypeSize(...HomeLayout.lockupLargest)
      .padding(.leading, HomeLayout.lockupInset(column: columnLeading, place: lockupLeading))
      // As wide as the bar's free room, so the inset moves the lockup and never the place the bar gives it.
      .frame(maxWidth: .infinity, alignment: .leading)
      .onGeometryChange(for: CGFloat.self) { proxy in
        proxy.frame(in: .global).minX
      } action: { leading in
        lockupLeading = leading
      }
  }

  // What stands at the list's foot. With no Mac what there is to do stands across it, on the home's own ground where it
  // has one, so no word of the steps shows between the buttons as they scroll under them; with one the scan button
  // floats at its trailing side.
  @ViewBuilder private func foot(in room: GeometryProxy) -> some View {
    if let firstActions {
      if !emptyBeside(in: room.size) {
        firstActions
          .frame(maxWidth: SheetLayout.column)
          .padding(.horizontal, HomeLayout.inset)
          .padding(.top, HomeLayout.footTop)
          .padding(.bottom, HomeLayout.footBottom)
          .frame(maxWidth: .infinity)
          .background(oneColumn ? Colors.listGround : .clear)
      }
    } else if let add = home.add, addFloats {
      // A keyboard would bring it up onto the row whose name is typed.
      let covered = room.size.height + 1 < roomHeight
      addButton(add)
        .padding(.trailing, HomeLayout.addTrailing(side: addSide, in: room.size, clear: room.reserved()))
        .padding(.bottom, HomeLayout.addLift)
        .opacity(covered ? 0 : 1)
        .accessibilityHidden(covered)
    }
  }

  // How tall the home with no Mac stands, over what stands at the foot.
  private func emptyHeight(in room: CGSize) -> CGFloat {
    HomeLayout.emptyHeight(in: room.height, floating: floating(in: room))
  }

  // The height what stands at the foot of the list's room takes there, with the gap kept above it; zero with nothing.
  private func floating(in room: CGSize) -> CGFloat {
    if home.addLabelled {
      return emptyBeside(in: room) ? .zero : footHeight + HomeLayout.addGap
    }
    return home.add == nil || !addFloats
      ? .zero : max(addSide + HomeLayout.addLift, footHeight) + HomeLayout.addGap
  }

  // Whether the scan button stands in the bar, beside Settings: in a low room, as on a phone held sideways, and
  // in one the list outgrows, where floating it would stand over the Macs.
  private var addInBar: Bool {
    HomeLayout.addInBar(
      lowRoom: verticalSizeClass == .compact,
      floating: floatingRoom,
      list: listHeight,
      room: roomHeight
    )
  }

  // What the scan button in the bar does; nil where the home's foot says it in words.
  private var addAction: HomeAction? {
    home.addLabelled ? nil : home.add
  }

  // The height the round button takes of the list's room where it floats, with the gap kept above it; zero where it
  // never floats, with no Mac or where text is at an accessibility size.
  private var floatingRoom: CGFloat {
    home.add == nil || home.addLabelled || textSize.isAccessibilitySize
      ? .zero : HomeLayout.addRoom(side: addSide)
  }

  // From where the list's column ends to where the window does, which the bar's place for the home's buttons ends in.
  // None beside a page, where the sidebar's button ends that place before the column does, and the room would push the
  // two into the bar's More menu.
  private var barRoom: CGFloat {
    oneColumn ? HomeLayout.barRoom(column: columnTrailing, window: windowTrailing) : .zero
  }

  // Whether the round button floats at the foot of the list's room. Where text is at an accessibility size it stands at
  // the list's end instead: the list then outgrows its room, and floating it would stand over the rows.
  private var addFloats: Bool {
    !addInBar && !textSize.isAccessibilitySize
  }

  private var addEndsList: Bool {
    !addInBar && textSize.isAccessibilitySize
  }

  // What there is to do with no Mac, and under it the way to the page for adding one, where there is one.
  private var firstActions: HomeFirstActions? {
    guard home.addLabelled, let add = home.add else {
      return nil
    }
    return HomeFirstActions(add: add, other: home.empty?.other, send: tell)
  }

  // The buttons under the words of the home with no Mac, where the words stand beside its steps; nil where the foot
  // has the buttons.
  private func besideActions(in room: CGSize) -> HomeFirstActions? {
    emptyBeside(in: room) ? firstActions : nil
  }

  // Whether the home with no Mac stands its words beside its steps, with its buttons under them; never where text is at
  // an accessibility size, which would push them out of sight.
  private func emptyBeside(in room: CGSize) -> Bool {
    home.empty != nil && !textSize.isAccessibilitySize && HomeLayout.emptySideBySide(in: room)
  }

  private func addButton(_ add: HomeAction) -> some View {
    HomeAddButton(add: add, send: tell)
      .dynamicTypeSize(...HomeLayout.lockupLargest)
  }

  // How wide the list's column may grow: wider for the card beside the other Macs, and for the home with no Mac
  // standing its words beside its steps.
  private func column(in room: CGSize) -> CGFloat {
    if beside(in: room) {
      return HomeLayout.besideColumn
    }
    return emptyBeside(in: room) ? HomeLayout.emptyWideColumn : SheetLayout.column
  }

  // Whether the card stands beside the other Macs: in a wide list, with a card and other Macs to stand beside.
  private func beside(in room: CGSize) -> Bool {
    let card = home.openNow != nil || home.last != nil
    return card && !(home.macs.isEmpty && home.nearby.isEmpty) && HomeLayout.cardBeside(in: room.width)
  }

  // Macs, each with a paired Mac's menu and editor, the chosen one lit.
  private func rows(_ macs: [HomeMacState]) -> some View {
    HomeMacRows(macs: macs, chosen: chosen, oneCard: oneColumn, editor: home.editor, send: tell) { id in
      menu(for: id, details: true)
    }
  }

  // A paired Mac's menu, each item beside its symbol; a Mac not paired has none.
  @ViewBuilder private func menu(for id: String, details: Bool) -> some View {
    if let forget = home.menu.forgets[id] {
      if home.menu.controllable.contains(id) {
        Button(home.menu.openControlling, systemImage: Self.controlSymbol) { tell(.openControlling(id)) }
      }
      Button(home.menu.rename, systemImage: Self.renameSymbol) { tell(.main(.edit(.mac(id), .onRow))) }
      if details {
        Button(home.menu.details, systemImage: Self.detailsSymbol) { tell(.main(.select(.mac(id)))) }
      }
      Button(forget.title, systemImage: Self.forgetSymbol, role: .destructive) { forgetting = forget }
    }
  }

  // The symbols beside a Mac's menu's items, as the system's own menus set them, so their names stand on one edge.
  private static var controlSymbol: String {
    "cursorarrow"
  }

  private static var renameSymbol: String {
    "pencil"
  }

  private static var detailsSymbol: String {
    "info.circle"
  }

  private static var forgetSymbol: String {
    "trash"
  }

  // The open Mac's card coming in from a little above as it fades in; with Reduce Motion it only fades.
  private var entrance: RowEntrance {
    RowEntrance(travel: reduceMotion ? 0 : HomeLayout.cardEntrance)
  }
}

#if DEBUG
  #Preview("A Mac open, one column wide, light and dark") {
    LightAndDark {
      NavigationStack {
        HomeList(
          home: PreviewStates.homeOpen,
          chosen: nil,
          oneColumn: true,
          overVisit: false,
          inSight: true,
          live: PreviewStates.wallpaper,
          listOverNote: .constant(false)
        ) { _ in }
      }
      .frame(width: PreviewStates.phoneWidth, height: PreviewStates.iPadSize.height)
    }
  }

  #Preview("A few Macs beside their page") {
    NavigationStack {
      HomeList(
        home: PreviewStates.home(PreviewStates.homeMacs),
        chosen: .mac("Office"),
        oneColumn: false,
        overVisit: false,
        inSight: true,
        live: EmptyView(),
        listOverNote: .constant(false)
      ) { _ in }
    }
    .frame(width: MainLayout.sidebarWidth, height: PreviewStates.iPadSize.height)
  }
#endif
