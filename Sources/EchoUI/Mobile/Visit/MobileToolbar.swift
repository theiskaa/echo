import SwiftUI

/// The bar over a visit on iOS: the Mac's name and where it stands in the title's place, the Mac's controls as the
/// bar's width arranges them (``MobileBarLayout``), and apart from them at the trailing end, in its own glass,
/// Disconnect, or Cancel before the Mac let this device in. Once a visit ended, Close, in a window more than one column
/// wide: one column wide the way back is there for it.
struct MobileToolbar: ToolbarContent {
  /// What the bar shows.
  let bar: HeaderState
  /// What the window adds to the View menu after the controls; nil for nothing.
  let windowItems: WindowItemsState?
  /// The saving mark's card, while it is open.
  let savingCard: SavingCardState?
  /// The page's width, which the bar has.
  let width: CGFloat
  /// Whether the window is one column wide.
  let oneColumn: Bool
  /// Whether the person asked for less motion.
  let reduceMotion: Bool
  let send: (MobileEvent) -> Void

  var body: some ToolbarContent {
    // The words stand in the title's place and not at the bar's leading side itself: there the bar lays a view as
    // narrow as the view can be, which leaves no name, and puts one too wide for it away with the button. In the
    // title's place they get what they ask for, or the room the bar has free when that is less. The bar measures them
    // again as they change, but not as the page's width does, so they are made again for each width of the page, as
    // when it turns or folds.
    ToolbarItem(placement: .principal) {
      title
        .id(width)
    }
    // The Mac's own controls, on their own faces: the system's glass behind them would be a second capsule. A window
    // one column wide has no room for them beside the Mac's name, so they fold into one menu there, which the window's
    // own items close. Where the bar has room, Watch and Control stand before it as one button, the two one group of
    // even buttons in one glass capsule, as the system groups its own.
    if let controls = bar.controls {
      switch layout.modeSwitch {
      case .button:
        ToolbarItem(placement: .primaryAction) {
          HStack(spacing: ViewerLayout.barButtonGap) {
            headerControls(controls)
          }
        }
      case .menu:
        ToolbarItemGroup(placement: .primaryAction) {
          headerControls(controls)
        }
      case .segments:
        ToolbarItem(placement: .primaryAction) {
          // At the trailing side of the room the bar gives them, beside Disconnect, whichever of their widths fits.
          headerControls(controls)
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .sharedBackgroundVisibility(.hidden)
        // With no menu bar to hold the window's items, they stand in a View menu of their own after the controls.
        if let items = windowItems, items.ownMenu {
          ToolbarItem(placement: .primaryAction) {
            ViewMenu(title: controls.controlsMenu) {
              ViewMenuItems(state: items, sound: controls.sound, send: send)
            }
          }
        }
      }
    }
    // Where the bar has the room, the palette's button after the controls, in the accent; then Disconnect in a glass
    // of its own, so a thumb going for either never lands on it.
    if let leave = bar.leave ?? (oneColumn ? nil : bar.close) {
      if layout.modeSwitch == .segments, let palette = windowItems?.palette {
        ToolbarItem(placement: .primaryAction) {
          paletteButton(palette)
        }
      }
      if layout.leaveApart {
        ToolbarSpacer(.fixed, placement: .primaryAction)
      }
      ToolbarItem(placement: .primaryAction) {
        leaveButton(leave)
      }
    }
  }

  private var layout: MobileBarLayout {
    MobileBarLayout(width: width, oneColumn: oneColumn, controls: bar.controls != nil)
  }

  // The Mac's controls as the bar's width shows Watch and Control, the window's items after them in the menu they
  // fold into.
  private func headerControls(_ controls: ViewerChromeState) -> some View {
    HeaderControls(state: controls, pulse: bar.pulse, modeSwitch: layout.modeSwitch, middle: layout.middle) {
      send(.main($0))
    } lead: {
      PaletteMenuItem(title: windowItems?.menuPalette) { send(.openPalette) }
    } more: {
      if let items = windowItems {
        ViewMenuItems(state: items, sound: controls.sound, send: send)
      }
    }
  }

  // Disconnect, Cancel before the Mac let this device in, or Close once the visit ended: the system's close symbol in
  // its round button on every width, still named, shown large and told in words.
  private func leaveButton(_ leave: String) -> some View {
    Button(leave, systemImage: MobileBarLayout.leaveSymbol) { send(.main(.viewer(.leave))) }
      .labelStyle(.iconOnly)
      .help(leave)
      .accessibilityLabel(leave)
      .accessibilityShowsLargeContentViewer()
  }

  // Actions, the round button that opens the command palette by touch, its symbol in the accent.
  private func paletteButton(_ palette: String) -> some View {
    Button {
      send(.openPalette)
    } label: {
      Image(systemName: KeyRowSymbols.palette)
        .foregroundStyle(Color.accentColor)
    }
    .help(palette)
    .accessibilityLabel(palette)
    .accessibilityShowsLargeContentViewer()
  }

  // The bar's words: whole where the bar gives them the room they take, and where it gives less, sharing it by their
  // own rule (``HeaderTitle``), from the leading edge so the name stands where it does on every page. Given exactly
  // the room they take, the two in their stack alone can still cut the state: the stack offers the state half the
  // room first where its words are a little shorter than the name, as its dot and gap don't shrink. Beside Watch ·
  // Control as one button, and on a bar of the middle width, the name always stands over the state: asked for on one
  // line, the bar gives them their room before the controls and leaves the controls out. Where the Mac stands, as
  // between Watching and Controlling, swaps in its place, the name still.
  private var title: some View {
    HStack(spacing: MainLayout.headerGap) {
      ViewThatFits(in: .horizontal) {
        words
          .fixedSize()
        words
      }
      .modifier(ModeSwitchMotion(value: bar.status, reduces: reduceMotion))
      if let saving = bar.saving {
        savingMark(saving)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  // The Mac's name with its sound marked after it, and where the Mac stands.
  private var words: some View {
    HeaderTitle(header: bar, stacked: layout.stacked, swapsState: true, sound: bar.controls?.sound) {
      send(.main(.viewer(.wantSound($0))))
    }
  }

  // The mark that says the device saves, after the bar's words, a button of its own beside their one header; its card
  // opens from it while the state has one, on the page's ground, in a popover, which a room too narrow for one shows as
  // a sheet as tall as the card. Esc on a keyboard closes it, as a tap outside it does.
  private func savingMark(_ saving: SavingMarkState) -> some View {
    SavingMark(state: saving) { send(.openSaving) }
      .popover(isPresented: Binding(get: { savingCard != nil }, set: { if !$0 { send(.closeSaving) } })) {
        if let card = savingCard {
          SavingCard(state: card, set: { send(.saveEnergy($0)) }, close: { send(.closeSaving) })
            .presentationBackground(Colors.page)
        }
      }
  }
}
