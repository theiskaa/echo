import SwiftUI

/// The two rails a sideways picture stands between (``StageStand``), in place of the system's bar and the keys row, a
/// thumb each. On the keys' rail, top to bottom: the way back to the list, round on glass, and the keys (``KeyRail``).
/// On the tools' rail across the picture: Disconnect, round on glass; the menu of the bar's controls and, under the
/// Mac's name, the window's items, the way to point and the Mac's sound among them, with the display, while the Mac has
/// more than one, and Watch · Control under it in one capsule; and at the foot the keys' tools (``RailTools``),
/// Actions, More, the arrows and the keyboard's key. While the person watches a Mac they may control the rails go
/// quiet: the ways out, the menu and the display, which stay where they stood, and at the thumb, where the keys will
/// stand, Take Control, round, with its words under it, and Actions above it, as the watching bar is in the keys row's
/// place under a picture held upright (``WatchingBar``), so nothing stands over the Mac's picture but the speaker at
/// its top right (``SoundButton``); while the link is tried again Take Control fades out in place and Actions stays.
/// The keys and their tools rise a little as they fade in, and go the same way. Left alone for a while they fade back,
/// so the picture leads (``RailRest``). While Echo's keyboard is up, the keys leave the rails for the row on the
/// keyboard, and each keeps its top.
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
    switch event {
    case .press(let key), .landed(let key):
      send(.keys(event))
      touches.held.insert(key)
    case .lift(let key), .cancel(let key):
      send(.keys(event))
      touches.held.remove(key)
    case .activate, .showCommands:
      use(.keys(event))
    default:
      send(.keys(event))
    }
  }

  // The way back, then the keys, or at the thumb what a person who watches may do.
  private var keysRail: some View {
    VStack(spacing: RailLayout.spacing) {
      if let back = items?.back {
        round(back, symbol: Self.backSymbol) { use(.goBack) }
      }
      if let watching {
        Spacer(minLength: .zero)
        watchingFoot(watching)
      } else if let keys {
        // On the curve Echo's keyboard comes and goes on, as the row the keys go to on it.
        KeyRail(state: keys, side: side, panelWidth: panelWidth, filesTop: filesTop) {
          used($0)
        }
        .transition(entrance)
      }
    }
    .frame(width: width)
    .frame(maxHeight: .infinity, alignment: .top)
  }

  // Disconnect, or Cancel before the Mac let this device in, then the bar's controls, and at the foot the keys' tools.
  private var toolsRail: some View {
    VStack(spacing: RailLayout.spacing) {
      if let leave = bar.leave {
        round(leave, symbol: MobileBarLayout.leaveSymbol) { use(.main(.viewer(.leave))) }
      }
      controls
      if watching == nil, let keys {
        RailTools(state: keys, keysRoom: height - keysTop) { used($0) }
          .transition(entrance)
      }
    }
    .frame(width: width)
    .frame(maxHeight: .infinity, alignment: .top)
  }

  // How far down the rails the keys' card stands: under the way back, where there is one.
  private var keysTop: CGFloat {
    items?.back == nil ? .zero : width + RailLayout.spacing
  }

  private func round(_ name: String, symbol: String, action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Image(systemName: symbol)
        .barGlyph()
        .frame(width: width, height: width)
        .contentShape(.circle)
    }
    .buttonStyle(.plain)
    .glassEffect(.regular.interactive(), in: .circle)
    .named(name)
    .accessibilityShowsLargeContentViewer()
    .dynamicTypeSize(...RailLayout.largestText)
  }

  // The keys' coming and going, by a little: each fills its rail, so by its own height it would cross the screen.
  private var entrance: RowEntrance {
    RowEntrance(travel: reduceMotion ? .zero : Motion.keysSwapRise)
  }

  // The menu, the button of the windows' card or else the display while the Mac has more than one, and Watch · Control,
  // in one capsule; without the last while Take Control stands at the thumb. The menu is first, so it stands in one
  // place either way, and a second tap where Watch was opens nothing. The second button takes its height
  // from the keys' tools under it, whose lines are then 42.5 points on a page 390 tall and 38.75 on one 375 tall,
  // rather than 44; where they would be too short for a finger, the menu has it.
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
    RailLayout.holdsDisplay(height: height, width: width, leaves: bar.leave != nil, tools: toolCount)
  }

  // How many of the keys' tools stand on the rail: none while watching, as the keys don't show.
  private var toolCount: Int {
    guard watching == nil, let keys else {
      return .zero
    }
    let cards = RailKeys.cards(left: keys.left, middle: keys.middle, shortcuts: keys.shortcuts, right: keys.right)
    return cards.tools.count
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
    }
    .buttonStyle(.plain)
    .modifier(PointerLight(outline: .circle))
    .accessibilityShowsLargeContentViewer()
  }

  // Actions, as on the row, and Take Control under the thumb, round, with its words under it.
  private func watchingFoot(_ watching: WatchingBarState) -> some View {
    VStack(spacing: WatchingBarLayout.railGap) {
      Button {
        use(.openPalette)
      } label: {
        KeyRowGlyph(face: .symbol(KeyRowSymbols.palette))
      }
      .buttonStyle(.circle(.secondary, WatchingBarLayout.railButton))
      .named(watching.actions)
      .accessibilityShowsLargeContentViewer {
        Label(watching.actions, systemImage: KeyRowSymbols.palette)
      }
      take(watching)
    }
    .frame(maxWidth: .infinity)
    .padding(.bottom, RailLayout.inset)
    .dynamicTypeSize(...RailLayout.largestText)
    .animation(Motion.strong(Motion.crossFade), value: watching.reconnecting)
  }

  // Take Control, round, with its words under it, faded out in place while the link is tried again.
  private func take(_ watching: WatchingBarState) -> some View {
    VStack(spacing: WatchingBarLayout.railGap) {
      Button {
        use(.main(.viewer(.control)))
      } label: {
        Image(systemName: Self.takeSymbol)
          .font(Typography.pageButton)
          .symbolEffect(.bounce, value: watching.pulse)
      }
      .buttonStyle(.circle(.primary, WatchingBarLayout.railButton))
      .accessibilityLabel(watching.take)
      .accessibilityHint(watching.note)
      Text(watching.take)
        .font(Typography.railWords)
        .multilineTextAlignment(.center)
        .lineLimit(2)
        .minimumScaleFactor(WatchingBarLayout.leastScale)
        .accessibilityHidden(true)
    }
    .opacity(watching.reconnecting ? 0 : 1)
    .disabled(watching.reconnecting)
    .accessibilityHidden(while: watching.reconnecting)
  }

  private static let backSymbol = "chevron.backward"
  private static let takeSymbol = "cursorarrow"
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
