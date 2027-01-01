import SwiftUI

/// The two rails a sideways picture stands between (``StageStand``), in place of the system's bar and the keys row, a
/// thumb each. On the keys' rail, top to bottom: the way back to the list, round on glass, and the keys (``KeyRail``).
/// On the tools' rail across the picture: the menu of the bar's controls and, under the Mac's name, the window's items,
/// the way to point and the Mac's sound among them, and last Disconnect; with the menu the display, while the Mac has
/// more than one, and Watch · Control under it in one capsule; and at the foot the keys' tools (``RailTools``),
/// Actions, More, the arrows and the keyboard's key. While the person watches a Mac they may control the rails go
/// quiet: the way back, the menu and the display, which stay where they stood, and at the thumb, where the keys will
/// stand, Take Control, round, with its words under it (``RailTake``), while Actions stays where it is among the tools
/// across the picture, as it does in the keys row's place under a picture held upright (``WatchingBar``), so nothing
/// stands over the Mac's picture but the speaker at its top right (``SoundButton``); while the link is tried again Take
/// Control fades out in place and Actions stays. The keys and their tools rise a little as they fade in, once what
/// stood there has faded out. Left alone for a while they fade back, so the picture leads (``RailRest``). While Echo's
/// keyboard is up, the keys leave the rails for the row on the keyboard, and each keeps its top.
struct StageRail: View {
  let bar: HeaderState
  /// The window's own items, for the menu.
  let items: WindowItemsState?
  /// The keys on the rails; nil while they don't show there, as while Echo's keyboard brings them to the picture's
  /// foot.
  let keys: KeyRowState?
  /// What stands at the thumb while the person watches a Mac they may control; nil otherwise.
  let watching: WatchingBarState?
  /// Which side of the page the keys' rail stands on.
  let side: StageStand.Side
  /// How wide each rail is, and so each of its round buttons and cards.
  let width: CGFloat
  /// How tall the rails are, which says how far up the tools end with the keys: given, as the tools' own place moves
  /// while they rise in.
  let height: CGFloat
  /// How wide the panel of the Mac's commands is, over the picture's room.
  let panelWidth: CGFloat
  /// The picture's room in the rails' (``KeyRail``).
  let picture: CGRect
  /// How far down the rails the files card's place at the picture's foot begins, which the keys' tip ends over; nil
  /// while that place is at the picture's top.
  let filesTop: CGFloat?
  let send: (MobileEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  // The keys fingers hold and what was used on the rails, which their rest alone reads.
  @State private var touches = RailUse()

  var body: some View {
    HStack(alignment: .top, spacing: .zero) {
      switch side {
      case .leading:
        keysRail
          .modifier(rest)
        Spacer(minLength: .zero)
        toolsRail
          .modifier(rest)
      case .trailing:
        toolsRail
          .modifier(rest)
        Spacer(minLength: .zero)
        keysRail
          .modifier(rest)
      }
    }
    .frame(maxHeight: .infinity, alignment: .top)
    .modifier(KeysSettle(watching: watching != nil, talks: keys?.talk != nil))
    .environment(\.keysHome, .rail)
    // Over both rails and the picture between them, so a key's callout and the arrows' dial stand toward the picture.
    .modifier(KeyRowPopupLayer(onRail: true))
    .coordinateSpace(KeyRowLayout.rowSpace)
    .dynamicTypeSize(...KeyRowLayout.largestText)
  }

  // The rails gone quiet once nothing on them is used for a while.
  private var rest: RailRest {
    RailRest(controls: watching == nil, keys: keys, use: touches)
  }

  // Something on the rails was used, which brings them back: sent first, so nothing here is ahead of a key.
  private func use(_ event: MobileEvent) {
    send(event)
    touches.uses += 1
  }

  // A key was used: held from its landing to its lift, which keeps the rails up and starts their wait anew, as a
  // press by Switch Control or a keyboard does, and not each move of a finger on it.
  private func used(_ event: KeyRowEvent) {
    send(.keys(event))
    touches.note(event)
  }

  // The way back, then the keys, or at the thumb what a person who watches may do.
  private var keysRail: some View {
    VStack(spacing: RailLayout.spacing) {
      if let back = items?.back {
        RailButton(name: back, symbol: Self.backSymbol, width: width) { use(.goBack) }
      }
      if let watching {
        Spacer(minLength: .zero)
        RailTake(state: watching, side: width, send: use)
          .padding(.bottom, RailLayout.inset)
          .transition(PlaceSwap())
      } else if let keys {
        KeyRail(state: keys, side: side, panelWidth: panelWidth, picture: picture, filesTop: filesTop) {
          used($0)
        }
        .transition(keysSwap)
      }
    }
    .frame(width: width)
    .frame(maxHeight: .infinity, alignment: .top)
  }

  // The menu with the bar's controls, and at the foot the keys' tools, or while the person watches Actions alone. Their
  // room is the same either way, though Watch · Control leaves the capsule over them, so Actions stands still.
  private var toolsRail: some View {
    controls
      .frame(maxHeight: .infinity, alignment: .top)
      .overlay(alignment: .bottom) {
        if let cards {
          RailTools(
            cards: cards,
            state: watching == nil ? keys : nil,
            watching: watching,
            keysRoom: height - keysTop,
            actions: { use(.openPalette) },
            send: used
          )
          .frame(height: RailLayout.toolsRoom(height: height, width: width, buttons: buttons))
          .transition(keysSwap)
        }
      }
  }

  // The keys' cards, which taking control brings while the person watches; nil while there are no keys.
  private var cards: KeyRowCards? {
    watching?.cards ?? keys?.cards
  }

  // How many buttons the capsule holds while the person controls the Mac.
  private var buttons: Int {
    let hasSecond = holdsDisplay && (items?.windows != nil || bar.controls?.shownDisplayName != nil)
    return 1 + (hasSecond ? 1 : 0) + (bar.controls == nil ? 0 : 1)
  }

  // How far down the rails the keys' card stands: under the way back, where there is one.
  private var keysTop: CGFloat {
    items?.back == nil ? .zero : width + RailLayout.spacing
  }

  // The keys and Take Control giving way to each other. The keys rise by a little: they fill the rail, so by their own
  // height they would cross the screen.
  private var keysSwap: PlaceSwap {
    PlaceSwap(rise: reduceMotion ? .zero : Motion.keysSwapRise)
  }

  // The menu, the button of the windows' card or else the display while the Mac has more than one, and Watch · Control,
  // in one capsule; without the last while Take Control stands at the thumb. The menu is first, so it stands in one
  // place either way, and a second tap where Watch was opens nothing. The second button takes its height from the keys'
  // tools under it, whose five lines are then still 44 points on a page 390 tall, and 42 on one 375 tall; where they
  // would be too short for a finger, the menu has it.
  private var controls: some View {
    VStack(spacing: .zero) {
      menu
      if holdsDisplay, let windows = items?.windows {
        WindowsButton(state: windows, grouped: true) { use(.keys($0)) }
      } else if holdsDisplay, let controls = bar.controls, let shown = controls.shownDisplayName {
        DisplayButton(state: controls, shown: shown, look: .grouped) { use(.main($0)) }
          .buttonStyle(.plain)
          .modifier(PointerLight(outline: .circle))
      }
      if watching == nil, let controls = bar.controls {
        ModeButton(state: controls, pulse: bar.pulse) { use(.main($0)) }
      }
    }
    .padding(.vertical, (width - ViewerLayout.barButton) / 2)
    .frame(width: width)
    .glassEffect(.regular, in: .capsule)
    .dynamicTypeSize(...RailLayout.largestText)
  }

  // Whether the display, or the windows' card in its place, has its own button on the rail.
  private var holdsDisplay: Bool {
    let tools = cards.map { RailKeys.cards($0).tools.count } ?? .zero
    return RailLayout.holdsDisplay(height: height, width: width, tools: tools)
  }

  // The bar's controls, then under the Mac's name the window's items, the way to point and the Mac's sound among
  // them. The name heads those, as the system draws no heading over the row of controls the menu starts with.
  private var menu: some View {
    ViewMenu(title: bar.controls?.controlsMenu ?? bar.name, grouped: true) {
      PaletteMenuItem(title: items?.menuPalette) { use(.openPalette) }
      if let controls = bar.controls {
        let displays = !holdsDisplay || items?.windows != nil
        ControlsMenuItems(state: controls, modes: false, displays: displays) { use(.main($0)) }
      }
      if let items {
        Section(bar.name) {
          ViewMenuItems(
            state: items,
            sound: bar.controls?.sound,
            windows: holdsDisplay ? nil : items.windows,
            send: use
          )
        }
      }
      LeaveMenuItem(title: bar.leave) { use(.main(.viewer(.leave))) }
    }
    .buttonStyle(.plain)
    .modifier(PointerLight(outline: .circle))
    .accessibilityShowsLargeContentViewer()
  }

  private static let backSymbol = "chevron.backward"
}

#if DEBUG
  #Preview("Either side of a sideways phone's picture, for either hand: controlling, then watching; light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ForEach([StageStand.Side.leading, .trailing], id: \.self) { side in
          ForEach([false, true], id: \.self) { watches in
            StageRail(
              bar: PreviewStates.headerOnStage,
              items: PreviewStates.windowItems(keys: "Hide Keys", sends: !watches),
              keys: PreviewStates.keyRow,
              watching: watches ? PreviewStates.watchingBar : nil,
              side: side,
              width: RailLayout.width(key: KeyRowLayout.key),
              height: 390,
              panelWidth: 600,
              picture: CGRect(x: 56, y: 0, width: 638, height: 390),
              filesTop: 310
            ) { _ in }
            .coordinateSpace(KeyRowLayout.room)
            .frame(width: 750, height: 390)
          }
        }
      }
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
