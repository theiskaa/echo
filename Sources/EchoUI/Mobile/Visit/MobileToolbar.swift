import SwiftUI

/// The bar over a visit on iOS: the Mac's name and where it stands in the title's place; which of its displays shows,
/// while it has more than one (``DisplayButton``), and Watch and Control, as the bar's width shows them
/// (``MobileBarLayout``), the two controls switched in the middle of a visit; one menu the picture's
/// other controls fold into, with what the window adds; and apart from them at the trailing end, in its own glass,
/// Disconnect, or Cancel before the Mac let this device in. So the bar is the same on a phone, a folding one open, and
/// an iPad. With no picture to control, a bar more than one column wide has Actions beside Disconnect, as nothing else
/// on the page opens it by touch. Once a visit ended, Close, in a window more than one column wide: one column wide the
/// way back is there for it.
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
    // The picture's controls fold into one menu, which the window's own items close. One column wide, where the bar has
    // room, the display and Watch and Control stand before it as a button each, one group of even buttons in one glass
    // capsule, as the system groups its own. Wider, the display is a button of the bar's own, Watch and Control two
    // segments on their own face, as the system's glass behind them would be a second capsule, and the menu a button of
    // the bar's own after them.
    if let controls = bar.controls {
      switch layout.modeSwitch {
      case .button:
        ToolbarItem(placement: .primaryAction) {
          HStack(spacing: ViewerLayout.barButtonGap) {
            foldedControls(controls)
          }
        }
      case .menu:
        ToolbarItemGroup(placement: .primaryAction) {
          foldedControls(controls)
        }
      case .segments:
        if let shown = controls.shownDisplayName {
          ToolbarItem(placement: .primaryAction) {
            DisplayButton(state: controls, shown: shown, look: layout.namesDisplay ? .named : .symbol) {
              send(.main($0))
            }
          }
          ToolbarSpacer(.fixed, placement: .primaryAction)
        }
        ToolbarItem(placement: .primaryAction) {
          ModeSegments(state: controls, pulse: bar.pulse, iconsOnly: layout.iconsOnly) { send(.main($0)) }
        }
        .sharedBackgroundVisibility(.hidden)
        ToolbarItem(placement: .primaryAction) {
          foldedControls(controls)
        }
      }
    }
    // Actions, with no controls whose menu or keys hold it: while the Mac connects, waits for Allow or is locked.
    if let actions {
      ToolbarItem(placement: .primaryAction) {
        paletteButton(actions)
      }
    }
    // Disconnect in a glass of its own, so a thumb going for the controls never lands on it.
    if let leave = bar.leave ?? (oneColumn ? nil : bar.close) {
      if layout.leaveApart {
        ToolbarSpacer(.fixed, placement: .primaryAction)
      }
      ToolbarItem(placement: .primaryAction) {
        leaveButton(leave)
      }
    }
  }

  private var layout: MobileBarLayout {
    MobileBarLayout(width: width, oneColumn: oneColumn, controls: bar.controls != nil || actions != nil)
  }

  // Actions' name where the bar has it as a button of its own: more than one column wide, beside the button that
  // leaves, with no controls.
  private var actions: String? {
    let leaves = bar.leave ?? bar.close != nil
    return !oneColumn && leaves && bar.controls == nil ? windowItems?.palette : nil
  }

  // Actions, the round button that opens the command palette by touch.
  private func paletteButton(_ palette: String) -> some View {
    Button {
      send(.openPalette)
    } label: {
      Image(systemName: KeyRowSymbols.palette)
    }
    .help(palette)
    .accessibilityLabel(palette)
    .accessibilityShowsLargeContentViewer()
  }

  // The menu the picture's controls fold into, the window's items after them, and the display and Watch and Control
  // before it or in it as the bar's width shows them.
  private func foldedControls(_ controls: ViewerChromeState) -> some View {
    FoldedControls(state: controls, pulse: bar.pulse, modeSwitch: layout.modeSwitch) {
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
  // a sheet as tall as the card. A phone held sideways has the room, and would show a sheet over its whole screen. Esc
  // on a keyboard closes it, as a tap outside it does.
  private func savingMark(_ saving: SavingMarkState) -> some View {
    SavingMark(state: saving) { send(.openSaving) }
      .popover(isPresented: Binding(get: { savingCard != nil }, set: { if !$0 { send(.closeSaving) } })) {
        if let card = savingCard {
          SavingCard(state: card, set: { send(.saveEnergy($0)) }, close: { send(.closeSaving) })
            .presentationBackground(Colors.page)
            .presentationCompactAdaptation(horizontal: .sheet, vertical: .popover)
        }
      }
  }
}
