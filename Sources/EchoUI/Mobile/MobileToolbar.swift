import SwiftUI

/// The bar over a visit on iOS: the Mac's name and where it stands in the title's place, the Mac's controls as the
/// bar's width arranges them (``MobileBarLayout``) and Disconnect, or Cancel before the Mac let this device in.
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
    // own items close. Where the bar has room, Watch and Control stand before it as one button, and the two and
    // Disconnect are one group of even buttons in one glass capsule, as the system groups its own.
    if let controls = bar.controls {
      switch layout.modeSwitch {
      case .button:
        ToolbarItem(placement: .primaryAction) {
          HStack(spacing: ViewerLayout.barButtonGap) {
            headerControls(controls)
            if let leave = bar.leave, layout.leave == .grouped {
              groupedLeave(leave)
            }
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
              ViewMenuItems(state: items, send: send)
            }
          }
        }
      }
    }
    if let leave = bar.leave, layout.leave != .grouped {
      ToolbarItem(placement: .primaryAction) {
        leaveButton(leave)
      }
    }
  }

  private var layout: MobileBarLayout {
    MobileBarLayout(width: width, oneColumn: oneColumn, hasControls: bar.controls != nil)
  }

  // The Mac's controls as the bar's width shows Watch and Control, the window's items after them in the menu they
  // fold into.
  private func headerControls(_ controls: ViewerChromeState) -> some View {
    HeaderControls(state: controls, pulse: bar.pulse, modeSwitch: layout.modeSwitch) {
      send(.main($0))
    } more: {
      if let items = windowItems {
        ViewMenuItems(state: items, send: send)
      }
    }
  }

  // Disconnect, or Cancel before the Mac let this device in: in words where the bar has room, and as the system's close
  // symbol in its round button where it hasn't, still named, shown large and told in words.
  @ViewBuilder private func leaveButton(_ leave: String) -> some View {
    if layout.leave == .words {
      Button(leave) { send(.main(.viewer(.leave))) }
    } else {
      Button(leave, systemImage: Self.leaveSymbol) { send(.main(.viewer(.leave))) }
        .labelStyle(.iconOnly)
        .help(leave)
        .accessibilityLabel(leave)
        .accessibilityShowsLargeContentViewer()
    }
  }

  // Disconnect, or Cancel, as the last of the group a narrow bar ends with: the close symbol, drawn as the group's
  // other buttons are, still named, shown large and told in words.
  private func groupedLeave(_ leave: String) -> some View {
    Button {
      send(.main(.viewer(.leave)))
    } label: {
      Image(systemName: Self.leaveSymbol)
        .barGlyph()
    }
    .buttonStyle(.plain)
    .help(leave)
    .accessibilityLabel(leave)
    .accessibilityShowsLargeContentViewer()
  }

  // Disconnect's symbol where the bar has no room for its words.
  private static var leaveSymbol: String {
    "xmark"
  }

  // The bar's words: whole where the bar gives them the room they take, and where it gives less, sharing it by their
  // own rule (``HeaderTitle``), from the leading edge so the name stands where it does on every page. Given exactly
  // the room they take, the two in their stack alone can still cut the state: the stack offers the state half the
  // room first where its words are a little shorter than the name, as its dot and gap don't shrink. Beside Watch ·
  // Control the name always stands over the state: asked for on one line, the bar gives them their room before the
  // switch and leaves the switch out.
  private var title: some View {
    HStack(spacing: MainLayout.headerGap) {
      // Where the Mac stands changes softly, as between Watching and Controlling: the words before and after
      // cross-fade.
      ZStack(alignment: .leading) {
        ViewThatFits(in: .horizontal) {
          HeaderTitle(header: bar, stacked: layout.modeSwitch == .button)
            .fixedSize()
          HeaderTitle(header: bar, stacked: layout.modeSwitch == .button)
        }
        .id(bar.status)
        .transition(.opacity)
      }
      .animation(reduceMotion ? Motion.reduced : Motion.modeChange, value: bar.status)
      if let saving = bar.saving {
        savingMark(saving)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  // The mark that says the device saves, after the bar's words, a button of its own beside their one header; its card
  // opens from it while the state has one, on the page's ground, in a popover, which a room too narrow for one shows as
  // a sheet half the screen's height. Esc on a keyboard closes it, as a tap outside it does.
  private func savingMark(_ saving: SavingMarkState) -> some View {
    SavingMark(state: saving) { send(.openSaving) }
      .popover(isPresented: Binding(get: { savingCard != nil }, set: { if !$0 { send(.closeSaving) } })) {
        if let card = savingCard {
          SavingCard(state: card, set: { send(.saveEnergy($0)) }, close: { send(.closeSaving) })
            .presentationBackground(Palette.page)
            #if os(iOS)
              .presentationDetents([.medium, .large])
            #endif
        }
      }
  }
}
