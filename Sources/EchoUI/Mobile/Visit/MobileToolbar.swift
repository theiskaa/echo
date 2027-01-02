import SwiftUI

/// The bar over a visit on iOS: the Mac's name and where it stands in the title's place; Watch and Control, and wider
/// than one column which of the Mac's displays shows, while it has more than one (``DisplayButton``), as the bar's
/// width shows them (``MobileBarLayout``); at any width the button of the card of the Mac's windows, in the display's
/// place (``WindowsButton``), unless the person's keys row has its key; one menu the picture's other controls fold
/// into, with what the window adds and, on a bar too narrow for its word, Disconnect last; and on a wider one that word
/// apart from them at the trailing end, in its own glass. With no picture there is no menu, and the word stands there
/// at any width, Cancel before the Mac let this device in and Disconnect after, and a bar more than one column wide has
/// Actions beside it, as nothing else on the page opens it by touch. Once a visit ended, Close, a round ✕, in a window
/// more than one column wide: one column wide the way back is there for it. So a ✕ here only ever closes.
struct MobileToolbar: ToolbarContent {
  /// What the bar shows.
  let bar: HeaderState
  /// What the window adds to the View menu after the controls; nil for nothing.
  let windowItems: WindowItemsState?
  /// Where the saving mark stands in the window, which its card opens from (``SavingPresenting``).
  @Binding var savingPlace: CGRect
  /// The page's width, which the bar has, and what the display reserves of it.
  let room: BarRoom
  /// Whether a clock shares the bar's row, shown or hidden, as on a folded iPhone Duo (``VisitBarRow``).
  let besideClock: Bool
  /// Whether it says the Mac's name and where the Mac stands (``MobileMainState/barNamesMac``).
  let namesMac: Bool
  /// Whether Take Control stands on the page.
  let takeControl: Bool
  /// Whether the window is one column wide.
  let oneColumn: Bool
  /// Whether the person asked for less motion.
  let reduceMotion: Bool
  /// The text's size.
  let typeSize: DynamicTypeSize
  let send: (MobileEvent) -> Void

  var body: some ToolbarContent {
    if besideClock {
      ToolbarItem(placement: .principal) {
        VisitBarRow(room: room) {
          if namesMac {
            title
          }
          if let controls = bar.controls {
            group(controls)
          } else if let leave = bar.leave {
            // As the system draws a word of the bar's own, at the same size whatever the text's.
            Button(leave) { send(.main(.viewer(.leave))) }
              .fontWeight(.medium)
              .buttonStyle(.glass)
              .controlSize(.large)
              .accessibilityShowsLargeContentViewer()
              .dynamicTypeSize(HomeLayout.barText)
          }
        }
      }
    } else {
      items
    }
  }

  // The bar's words and buttons as items of their own, which the system lays out.
  @ToolbarContentBuilder private var items: some ToolbarContent {
    // The words stand in the title's place and not at the bar's leading side itself: there the bar lays a view as
    // narrow as the view can be, which leaves no name, and puts one too wide for it away with the button. In the
    // title's place they get what they ask for, or the room the bar has free when that is less. The bar measures them
    // again as they change, but not as its room does, as when the page turns or folds, or a Duo's clock hides and
    // leaves its place to the bar: so they ask for that room, and stay where they are as it changes. Made again for
    // each room instead, they jumped to the bar's corner and slid back.
    if namesMac {
      ToolbarItem(placement: .principal) {
        title
          .frame(idealWidth: room.clear)
      }
    }
    // The picture's controls fold into one menu, which the window's own items close. One column wide it stands in one
    // glass capsule with the button for the Mac's windows, as the system groups its own, and with Watch and Control
    // before them as one button where the bar has room and Take Control doesn't stand on the page: one group at every
    // width, so it grows as the bar gets more room, where two would be swapped. Wider, the display is a button of the
    // bar's own, Watch and Control two segments on a glass of the bar's as tall as its buttons, and the menu a button
    // of the bar's own after them.
    if let controls = bar.controls {
      switch layout.modeSwitch {
      case .button, .menu:
        ToolbarItem(placement: .primaryAction) {
          group(controls)
        }
        .sharedBackgroundVisibility(.hidden)
      case .segments:
        if let windows = windowItems?.windows {
          ToolbarItem(placement: .primaryAction) {
            WindowsButton(state: windows, grouped: false) { send(.keys($0)) }
          }
          ToolbarSpacer(.fixed, placement: .primaryAction)
        } else if let shown = controls.shownDisplayName {
          ToolbarItem(placement: .primaryAction) {
            DisplayButton(state: controls, shown: shown, look: layout.namesDisplay ? .named : .symbol) {
              send(.main($0))
            }
          }
          ToolbarSpacer(.fixed, placement: .primaryAction)
        }
        ToolbarItem(placement: .primaryAction) {
          ModeSegments(state: controls, pulse: bar.pulse, iconsOnly: layout.iconsOnly, inBar: true) {
            send(.main($0))
          }
        }
        ToolbarSpacer(.fixed, placement: .primaryAction)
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
    // The way out in a glass of its own, so a thumb going for the controls never lands on it.
    if layout.leave == .words, let leave = bar.leave {
      apart
      ToolbarItem(placement: .primaryAction) {
        Button(leave) { send(.main(.viewer(.leave))) }
      }
    } else if !oneColumn, let close = bar.close {
      apart
      ToolbarItem(placement: .primaryAction) {
        closeButton(close)
      }
    }
  }

  private var layout: MobileBarLayout {
    MobileBarLayout(
      width: room.width,
      end: room.end,
      oneColumn: oneColumn,
      controls: bar.controls != nil,
      actions: actions != nil,
      takeControl: takeControl,
      at: typeSize
    )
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
    .named(palette)
    .accessibilityShowsLargeContentViewer()
  }

  // A narrow bar's buttons in one capsule. The mode's is first, so the other two stay where they are as it comes and
  // goes, and its room is kept, so the Mac's name does too. The glass is its own: the bar's takes a new width at once,
  // where this one goes there with the switch.
  private func group(_ controls: ViewerChromeState) -> some View {
    HStack(spacing: ViewerLayout.barButtonGap) {
      if layout.hasModeButton {
        ModeButton(state: controls, pulse: bar.pulse) { send(.main($0)) }
          .transition(Motion.symbolSwap(still: reduceMotion))
      }
      if let windows = windowItems?.windows {
        WindowsButton(state: windows, grouped: true) { send(.keys($0)) }
      }
      foldedControls(controls)
    }
    .padding(.horizontal, ViewerLayout.barGroupPadding)
    .glassEffect(.regular.interactive(), in: .capsule)
    .padding(.leading, layout.keepsModeRoom ? ViewerLayout.barButton : .zero)
    .modifier(ModeSwitchMotion(value: layout.hasModeButton, reduces: reduceMotion))
  }

  // The menu the picture's controls fold into, the window's items after them, and Watch and Control in it where the bar
  // has no room for them.
  private func foldedControls(_ controls: ViewerChromeState) -> some View {
    FoldedControls(
      state: controls,
      name: bar.name,
      modeSwitch: layout.modeSwitch,
      displays: layout.modeSwitch.displaysInMenu || windowItems?.windows != nil
    ) {
      send(.main($0))
    } lead: {
      PaletteMenuItem(title: windowItems?.menuPalette) { send(.openPalette) }
    } more: {
      if let items = windowItems {
        ViewMenuItems(state: items, sound: controls.sound, send: send)
      }
      LeaveMenuItem(title: layout.leave == .menu ? bar.leave : nil) { send(.main(.viewer(.leave))) }
    }
  }

  // The gap that keeps the way out in a glass of its own.
  @ToolbarContentBuilder private var apart: some ToolbarContent {
    if layout.leaveApart {
      ToolbarSpacer(.fixed, placement: .primaryAction)
    }
  }

  // Close, once the visit ended: the system's close mark in its round button, still named, shown large and told in
  // words.
  private func closeButton(_ close: String) -> some View {
    Button(close, systemImage: MobileBarLayout.leaveSymbol) { send(.main(.viewer(.leave))) }
      .labelStyle(.iconOnly)
      .named(close)
      .accessibilityShowsLargeContentViewer()
  }

  // The bar's words: whole where the bar gives them the room they take, and where it gives less, sharing it by their
  // own rule (``HeaderTitle``), from the leading edge so the name stands where it does on every page. Given exactly
  // the room they take, the two in their stack alone can still cut the state: the stack offers the state half the
  // room first where its words are a little shorter than the name, as its dot and gap don't shrink. One column
  // wide, and on a bar of the middle width, the name always stands over the state: asked for on one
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
      if let saving = bar.saving, !layout.isNarrow {
        savingMark(saving)
          .transition(.opacity)
      }
    }
    .animation(Motion.strong(Motion.crossFade), value: bar.saving == nil)
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  // The Mac's name and where the Mac stands, with its sound marked.
  private var words: some View {
    HeaderTitle(
      header: bar,
      stacked: layout.stacked,
      keepsNameLine: layout.isNarrow,
      swapsState: true,
      sound: bar.controls?.sound,
      hear: { send(.main(.viewer(.wantSound($0)))) },
      saving: layout.isNarrow ? bar.saving : nil,
      openSaving: { send(.openSaving) },
      savingMoved: { savingPlace = $0 }
    )
  }

  // The mark that says the device saves, after the bar's words, a button of its own beside their one header.
  private func savingMark(_ saving: SavingMarkState) -> some View {
    SavingMark(state: saving) { send(.openSaving) }
      .onGeometryChange(for: CGRect.self) { proxy in
        proxy.frame(in: .global)
      } action: { place in
        savingPlace = place
      }
  }
}
