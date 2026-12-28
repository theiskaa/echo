import SwiftUI

/// The menu bar panel: a glass card under the glyph with only what matters. Arrow keys move through the Macs that
/// can be opened, Return opens one, Esc closes the panel.
public struct PanelView: View {
  let state: PanelState
  /// Counts the panel's openings: each one starts with nothing lit.
  let opening: Int
  /// Whether the panel is open: put away, its looking mark holds still.
  let isOpen: Bool
  let send: (PanelEvent) -> Void
  @State private var highlighted: PanelRow?
  // The Mac row the pointer is on, lit or not: a row that can't be opened says under it what would open it. Kept here,
  // as `highlighted` is, because a panel closing under the pointer never hears it leave.
  @State private var pointed: String?
  @FocusState private var focused: Bool
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  /// Creates the panel.
  ///
  /// - Parameters:
  ///   - state: What it draws.
  ///   - opening: Which opening this is.
  ///   - isOpen: Whether it is open, or put away where nobody sees it.
  ///   - send: Receives what the person does.
  public init(state: PanelState, opening: Int, isOpen: Bool, send: @escaping (PanelEvent) -> Void) {
    self.state = state
    self.opening = opening
    self.isOpen = isOpen
    self.send = send
  }

  /// The view's content.
  public var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      sharing
      separator
      macs
      separator
      menu
    }
    // Each opening draws the rows afresh as things stand, so nothing moves from how they stood at the last closing:
    // the switch's knob slides by itself whenever its value changes, and a panel opening with sharing turned on or
    // off meanwhile showed it slide.
    .id(opening)
    .padding(PanelLayout.inset)
    .frame(width: PanelLayout.width)
    .glassCard(radius: Radius.panel)
    // Rows come and go, and change, in one soft motion, and the card's height follows them: outside the glass, so its
    // shape moves with them.
    .animation(Motion.strong(Motion.panelChange), value: state)
    .focusable()
    .focused($focused)
    .focusEffectDisabled()
    .onKeyPress(.downArrow) { move(by: 1) }
    .onKeyPress(.upArrow) { move(by: -1) }
    .onKeyPress(.return) {
      guard let event = PanelSelection.event(for: highlighted, in: state.macs, menu: state.menu) else {
        return .ignored
      }
      send(event)
      return .handled
    }
    .onKeyPress(.escape) {
      send(.close)
      return .handled
    }
    .onAppear { focused = true }
    // A lit row that goes, as a Mac whose check says it isn't sharing, goes dark.
    .onChange(of: rows) {
      if let highlighted, !rows.contains(highlighted) {
        self.highlighted = nil
      }
    }
    .onChange(of: opening) {
      highlighted = nil
      pointed = nil
      focused = true
    }
    .topOfWindow()
    .environment(\.statusColor, state.statusColor)
  }

  // Sharing and its switch, then what stands under them while there is something to say: a callout, a problem's line
  // and the person here.
  @ViewBuilder private var sharing: some View {
    PanelHeader(
      title: state.shareTitle,
      detail: state.shareDetail,
      isOn: state.isSharing,
      isEnabled: state.canShare
    ) {
      send(.share($0))
    }
    ForEach(state.callouts, id: \.title) { callout in
      PanelCalloutView(callout: callout, send: send)
        .padding(PanelLayout.calloutMargin)
        .transition(entrance)
    }
    if let problem = state.problemLine {
      WarningLabel(text: problem)
        .padding(.horizontal, PanelLayout.rowPadding)
        .padding(.bottom, Spacing.s)
        .transition(entrance)
    }
    if let person = state.person {
      PanelPersonRow(person: person, send: send)
        .transition(entrance)
    }
  }

  // The other Macs under their heading: looking, none, or a row each, and how many more there are.
  @ViewBuilder private var macs: some View {
    Text(state.section)
      .font(Typography.section)
      .foregroundStyle(Colors.secondaryLabel)
      .padding(
        EdgeInsets(top: PanelLayout.sectionGap, leading: PanelLayout.rowPadding, bottom: Spacing.xs, trailing: 0)
      )
      .accessibilityAddTraits(.isHeader)
    if state.isLooking {
      LookingRow(title: state.lookingTitle, moves: isOpen)
        .transition(.opacity)
    }
    if state.isEmpty {
      PanelEmpty(title: state.emptyTitle, detail: state.emptyDetail, addMac: state.addMac) {
        send(.addMac)
      }
      .transition(.opacity)
    }
    ForEach(state.macs, id: \.choiceID) { mac in
      PanelMacRow(
        mac: mac,
        isHighlighted: highlighted == .mac(mac.choiceID),
        isPointed: pointed == mac.choiceID,
        hover: point(mac)
      ) {
        send(.open(id: mac.id))
      }
      .transition(entrance)
    }
    if let more = state.more {
      Text(more)
        .font(Typography.small)
        .foregroundStyle(Colors.secondaryLabel)
        .padding(
          EdgeInsets(top: Spacing.xs, leading: PanelLayout.rowPadding, bottom: Spacing.s, trailing: 0)
        )
        .transition(.opacity)
    }
  }

  // The panel's last rows, as a menu's.
  private var menu: some View {
    ForEach(state.menu) { entry in
      PanelMenuRow(
        title: entry.title,
        keys: entry.keys,
        shortcut: entry.shortcut,
        isLit: highlighted == entry.row,
        hover: light(entry.row)
      ) { send(entry.event) }
    }
  }

  // The rows the keyboard lands on.
  private var rows: [PanelRow] {
    PanelSelection.rows(state.macs, menu: state.menu)
  }

  private var separator: some View {
    Divider()
      .padding(.vertical, PanelLayout.sectionGap)
  }

  // A row comes in from a little above, fading; with Reduce Motion it only fades.
  private var entrance: RowEntrance {
    RowEntrance(travel: reduceMotion ? 0 : PanelLayout.rowEntrance)
  }

  private func move(by step: Int) -> KeyPress.Result {
    guard let next = PanelSelection.next(after: highlighted, step: step, in: rows) else {
      return .ignored
    }
    // The arrows move the light at once, both ways, as in a menu: a soft let-go would trail behind a held key.
    withTransaction(\.disablesAnimations, true) {
      highlighted = next
    }
    return .handled
  }

  // The pointer on a Mac's row: the row says its hint while the pointer stays, and is lit when it can be opened.
  private func point(_ mac: PanelMac) -> (Bool) -> Void {
    let lights = light(.mac(mac.choiceID), if: mac.canOpen)
    return { hovering in
      withAnimation(Motion.strong(hovering ? Motion.lightIn : Motion.lightOut)) {
        if hovering {
          pointed = mac.choiceID
        } else if pointed == mac.choiceID {
          pointed = nil
        }
      }
      lights(hovering)
    }
  }

  // The pointer lights the row it is on, as in a menu, and only one row at a time: a row that can't be opened isn't
  // lit, but leaving any row lets it go.
  private func light(_ row: PanelRow, if canLight: Bool = true) -> (Bool) -> Void {
    { hovering in
      if hovering, canLight {
        highlighted = row
      } else if !hovering, highlighted == row {
        highlighted = nil
      }
    }
  }
}

#if DEBUG
  @MainActor private func samplePanel(_ state: PanelState) -> some View {
    PanelView(state: state, opening: 0, isOpen: true) { _ in }
      .padding()
  }

  #Preview("Someone is using this Mac") {
    samplePanel(PreviewStates.panelInUse)
  }

  #Preview("Someone is using this Mac, dark") {
    samplePanel(PreviewStates.panelInUse)
      .preferredColorScheme(.dark)
  }

  #Preview("A shared Mac, with the row that pairs an iPhone or iPad") {
    samplePanel(PreviewStates.panelPairs)
  }

  #Preview("More Macs than it lists") {
    samplePanel(PreviewStates.panelMany)
  }

  #Preview("More Macs than it lists, dark") {
    samplePanel(PreviewStates.panelMany)
      .preferredColorScheme(.dark)
  }

  #Preview("Opening a Mac") {
    samplePanel(PreviewStates.panelOpening)
  }

  #Preview("No devices to open yet") {
    samplePanel(PreviewStates.panelEmpty)
  }

  #Preview("No devices to open yet, dark") {
    samplePanel(PreviewStates.panelEmpty)
      .preferredColorScheme(.dark)
  }

  #Preview("Looking for your devices") {
    samplePanel(PreviewStates.panelLooking)
  }

  #Preview("Looking for your devices, dark") {
    samplePanel(PreviewStates.panelLooking)
      .preferredColorScheme(.dark)
  }

  #Preview("Accessibility is off, with a Mac here that would control") {
    samplePanel(PreviewStates.panelWatchingOnly)
  }

  #Preview("Sharing couldn't start") {
    samplePanel(PreviewStates.panelCantListen)
  }

  #Preview("Sharing couldn't start, dark") {
    samplePanel(PreviewStates.panelCantListen)
      .preferredColorScheme(.dark)
  }

  #Preview("Pair your devices again") {
    samplePanel(PreviewStates.panelPairAgain)
  }

  #Preview("Pair your devices again, dark") {
    samplePanel(PreviewStates.panelPairAgain)
      .preferredColorScheme(.dark)
  }

  #Preview("Echo couldn't reopen") {
    samplePanel(PreviewStates.panelReopenFailed)
  }

  #Preview("Echo couldn't reopen, dark") {
    samplePanel(PreviewStates.panelReopenFailed)
      .preferredColorScheme(.dark)
  }

  #Preview("A Mac open here") {
    samplePanel(PreviewStates.panelVisiting)
  }

  #Preview("A Mac open here, dark") {
    samplePanel(PreviewStates.panelVisiting)
      .preferredColorScheme(.dark)
  }
#endif
