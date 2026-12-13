import SwiftUI

/// The home on iOS, in the split view's list: Echo's mark beside its name as the bar's title at its leading end, in
/// line with the list, and the gear that opens Settings at its trailing end; the Mac a visit is open to under "Open
/// now"; the other Macs, under "All" only then; one line that says what holding a Mac does; and Add a Mac floating at
/// the foot of the list at its trailing side, clear of any fold or camera the display reserves there, the list
/// scrolling under it and ending above it. One column wide the rows share a card, a tap on a row does what its end
/// shows, and the home stands on the ground of a page of lists. With room for the list and the page each row stands
/// alone, a tap chooses it and it is drawn chosen while its page shows beside. A paired Mac's row, held, opens a menu
/// at any width: Rename… opens the Mac's own editor of its name and icon by the row, Details shows its page, and Forget
/// asks first, as in Settings; VoiceOver has the three as the row's actions. Pulling the list down looks for the Macs
/// again. It says whether the open Mac's card is in sight, as it comes on screen and as it goes: while the list is, and
/// the card is scrolled into it.
struct HomeList<Live: View>: View {
  let home: HomeState
  /// The row drawn chosen, whose page shows beside the list.
  let chosen: SidebarItem?
  /// Whether the window is one column wide, the list alone in front of the pages.
  let oneColumn: Bool
  /// Whether the list is in sight.
  let inSight: Bool
  /// The still of the open visit's picture, for its card.
  let live: Live
  let send: (MobileEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @ScaledMetric(relativeTo: FormLook.tileGrowth) private var tileScale: CGFloat = 1
  // Add a Mac's side, as it grows with text, for keeping it clear of what the display reserves.
  @ScaledMetric(relativeTo: .title) private var addSide = HomeLayout.addButton
  // The Mac whose Forget was tapped in its menu, while its question is up.
  @State private var forgetting: RememberedMac?
  // Whether the open Mac's card is scrolled into the list's sight.
  @State private var cardScrolledIn = false
  // Where the list's column and the bar's place for the lockup start across the window.
  @State private var columnLeading: CGFloat = 0
  @State private var lockupLeading: CGFloat = 0

  var body: some View {
    GeometryReader { room in
      ScrollView {
        VStack(alignment: .leading, spacing: HomeLayout.sectionGap) {
          openNow
          if !home.macs.isEmpty {
            section(home.heading) {
              rows
            }
          }
          if let looking = home.looking {
            LookingRow(title: looking)
          }
          if let empty = home.empty {
            HomeEmpty(
              empty: empty,
              actions: oneColumn,
              sideBySide: HomeLayout.emptySideBySide(in: room.size),
              send: send
            )
            .frame(minHeight: HomeLayout.emptyHeight(in: room.size.height, floating: floating))
          }
          menuHint
        }
        .frame(maxWidth: column(in: room.size), alignment: .leading)
        .onGeometryChange(for: CGFloat.self) { proxy in
          proxy.frame(in: .global).minX
        } action: { leading in
          columnLeading = leading
        }
        .padding(.horizontal, HomeLayout.inset)
        .padding(.vertical, HomeLayout.listPadding)
        .frame(
          maxWidth: .infinity,
          minHeight: HomeLayout.emptyHeight(in: room.size.height, floating: floating) + HomeLayout.listPadding * 2,
          alignment: home.empty == nil ? .top : .center
        )
        .animation(reduceMotion ? Motion.reduced : Motion.slide, value: home.openNow?.id)
        .animation(reduceMotion ? Motion.reduced : Motion.slide, value: home.macs.map(\.id))
      }
      .refreshable { send(.main(.lookAgain)) }
      .safeAreaInset(edge: .bottom, alignment: .trailing, spacing: .zero) {
        if let add = home.add, home.floatsAdd(oneColumn: oneColumn) {
          HomeAddButton(add: add, labelled: home.addLabelled, send: send)
            .dynamicTypeSize(...HomeLayout.lockupLargest)
            .padding(.trailing, HomeLayout.addTrailing(side: addSide, in: room.size, clear: reserved(in: room)))
            .padding(.bottom, HomeLayout.addLift)
        }
      }
    }
    .background {
      if oneColumn {
        Palette.listGround
          .ignoresSafeArea()
      }
    }
    .forgetQuestion($forgetting, forget: home.menu.forget) { send(.settings($0)) }
    .onChange(of: inSight && home.openNow != nil && cardScrolledIn, initial: true) { _, cardInSight in
      send(.cardInSight(cardInSight))
    }
    // The title stays for VoiceOver and the app switcher; the bar shows the lockup in its place.
    .navigationTitle(home.title)
    .toolbarTitleDisplayMode(.inline)
    // With the editor's role the system's bar keeps the title's place at its leading side, in any room.
    .toolbarRole(.editor)
    .toolbar {
      ToolbarItem(placement: .principal) {
        lockup
      }
      ToolbarItem(placement: .primaryAction) {
        Button(home.settings, systemImage: "gearshape") { send(.openSettings) }
      }
    }
  }

  // The Mac open here in its card, under its heading: its tap goes back to the visit, and it has a paired Mac's menu.
  @ViewBuilder private var openNow: some View {
    if let open = home.openNow {
      section(open.heading) {
        OpenNowCard(card: open, live: live) { send(.showVisit) }
          .onScrollVisibilityChange { cardScrolledIn = $0 }
          .menuLift(corner: Radius.group)
          .contextMenu { menu(for: open.id, details: false) }
          .accessibilityActions { menu(for: open.id, details: false) }
          .macEditor(home.editor, for: .mac(open.id), at: .onRow, arrowEdge: .trailing) {
            send(.settings(.editor($0)))
          }
      }
      .transition(entrance)
    }
  }

  // Echo's mark and name in the bar, standing in as far as the list's column does, so the two line up in any room.
  private var lockup: some View {
    HomeLockup(name: home.title)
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

  // The places the display reserves in the list's room, each with its margins, as the fold of a device partly open
  // or a camera over the screen: only those in force now.
  private func reserved(in room: GeometryProxy) -> [CGRect] {
    guard #available(iOS 27.1, macOS 27.1, *) else {
      return []
    }
    let kinds: [ReservedRegion.Kind] = [.division, .occlusion]
    return kinds.flatMap { kind in
      room.reservedRegions(kind: kind)
        .filter(\.isActive)
        .map { region in
          let margins = region.margins
          return CGRect(
            x: region.frame.minX - margins.leading,
            y: region.frame.minY - margins.top,
            width: region.frame.width + margins.leading + margins.trailing,
            height: region.frame.height + margins.top + margins.bottom
          )
        }
    }
  }

  // The height the floating button takes at the foot of the list's room, with its lift; zero while it doesn't float.
  private var floating: CGFloat {
    home.floatsAdd(oneColumn: oneColumn) ? addSide + HomeLayout.addLift : .zero
  }

  // How wide the list's column may grow: wider for the home with no Mac standing its words beside its steps.
  private func column(in room: CGSize) -> CGFloat {
    home.empty != nil && HomeLayout.emptySideBySide(in: room) ? HomeLayout.emptyWideColumn : SheetLayout.column
  }

  // The corner of a row lifted by its menu: the shared card's one column wide, the row's own beside the page.
  private var liftCorner: CGFloat {
    oneColumn ? Radius.group : HomeLayout.rowCorner
  }

  // The line under the list one column wide, saying what a row's menu holds.
  @ViewBuilder private var menuHint: some View {
    if oneColumn, let hint = home.hint {
      Text(hint)
        .font(Typography.caption)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, HomeLayout.headingInset)
    }
  }

  // The Macs: one column wide in one card with a thin line between them, each row's end saying what its tap does;
  // with room for the list and the page each alone, the chosen one lit.
  private var rows: some View {
    VStack(spacing: oneColumn ? 0 : MainLayout.rowGap) {
      ForEach(home.macs) { mac in
        HomeMacRow(
          mac: mac,
          action: oneColumn ? mac.action : nil,
          isChosen: chosen == .mac(mac.id),
          corner: oneColumn ? 0 : HomeLayout.rowCorner
        ) {
          send(.main(oneColumn ? mac.action.event(for: mac.id) : .select(.mac(mac.id))))
        }
        .menuLift(corner: liftCorner)
        .contextMenu { menu(for: mac.id, details: true) }
        .accessibilityActions { menu(for: mac.id, details: true) }
        .macEditor(home.editor, for: .mac(mac.id), at: .onRow, arrowEdge: .trailing) {
          send(.settings(.editor($0)))
        }
        .overlay(alignment: .top) {
          if oneColumn, mac.id != home.macs.first?.id {
            Divider()
              .padding(.leading, HomeLayout.lineInset(tileScale: tileScale))
          }
        }
        .transition(.opacity)
      }
    }
    .background(oneColumn ? Palette.listCard : .clear, in: RoundedRectangle(cornerRadius: Radius.group))
    .clipShape(RoundedRectangle(cornerRadius: oneColumn ? Radius.group : 0))
  }

  // A part of the home under its heading, if it has one.
  private func section(_ heading: String?, @ViewBuilder content: () -> some View) -> some View {
    VStack(alignment: .leading, spacing: HomeLayout.headingGap) {
      if let heading {
        Text(heading)
          .font(Typography.section)
          .foregroundStyle(.secondary)
          .padding(.horizontal, HomeLayout.headingInset)
          .accessibilityAddTraits(.isHeader)
          .transition(.opacity)
      }
      content()
    }
  }

  // A paired Mac's menu; a Mac not paired has none.
  @ViewBuilder private func menu(for id: String, details: Bool) -> some View {
    if let paired = home.menu.macs[id] {
      Button(home.menu.rename) { send(.main(.edit(.mac(id), .onRow))) }
      if details {
        Button(home.menu.details) { send(.main(.select(.mac(id)))) }
      }
      Button(home.menu.forget, role: .destructive) { forgetting = paired }
    }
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
          inSight: true,
          live: PreviewStates.wallpaper
        ) { _ in }
      }
      .frame(width: PreviewStates.phoneWidth, height: PreviewStates.iPadSize.height)
    }
  }

  #Preview("A few Macs beside their page") {
    NavigationStack {
      HomeList(
        home: PreviewStates.home(PreviewStates.homeMacs),
        chosen: .mac("isswork"),
        oneColumn: false,
        inSight: true,
        live: EmptyView()
      ) { _ in }
    }
    .frame(width: MainLayout.sidebarWidth, height: PreviewStates.iPadSize.height)
  }
#endif
