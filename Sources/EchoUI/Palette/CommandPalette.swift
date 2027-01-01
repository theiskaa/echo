import SwiftUI

/// The command palette: one opaque panel hung near the room's top, on a phone just under the status bar, or on its side
/// by the screen's edge. Its search field stands inside it, concentric and as tall as a row, its glyph in the rows'
/// symbol column, and takes the keys as the palette opens, so the on-screen keyboard rises with it, and lets them go as
/// it leaves; on a narrow room a round close button stands beside it. Under it, in the room it and the foot leave of
/// the panel, the actions run lately, then Echo's actions in their sections, a section that can't run saying why once
/// and the others unnamed where an on-screen keyboard leaves few rows; while typing, one list, best first, the matched
/// letters bold. The lit row stands on a tint and is kept in sight. A hardware keyboard gets its keys as caps at the
/// foot, but for the accessibility text sizes, where the rows need the room. Every key works wherever the keys are: the
/// arrows, held ones moving on at the system's key repeat, Return, Esc and ⌘K, and with the list in front a letter
/// starts the search.
struct CommandPalette: View {
  // Where the keys go in it.
  private enum Focus: Hashable {
    case field
    case list
  }

  let state: PaletteState
  /// The room it stands in, clear of the bars, whatever a keyboard covers.
  let room: CGSize
  /// How far up the room's foot a keyboard covers, which its rows stop at.
  let keyboard: CGFloat
  /// Where the half of the room past a fold starts, which it stands in; zero for all the room.
  let start: CGFloat
  /// Where a fold across the room starts, which it ends over; nil with none.
  let fold: CGFloat?
  /// Whether it is going, closed, as it fades.
  let leaves: Bool
  /// How long its field waits for the keys as it comes, where an on-screen keyboard comes with them; nil for none.
  let keysAfter: Wait?
  let send: (PaletteEvent) -> Void
  @FocusState private var focus: Focus?
  @Environment(\.dynamicTypeSize) private var typeSize
  @ScaledMetric(relativeTo: .body) private var wideWidth = PaletteLayout.width
  @ScaledMetric(relativeTo: .body) private var field = PaletteLayout.row
  // How tall the rows stand together, as they last laid out.
  @State private var rowsHeight: CGFloat = .zero
  // How far up the keyboard covered as the palette began to go, which its rows still stop at as it fades: the keyboard
  // goes from under it then, and it grew after that. Nil while it stands.
  @State private var coverLeft: CGFloat?
  // What the field shows, following what is typed both ways. The field is bound to it rather than to a binding made
  // afresh each time the window draws, which UIKit takes as new text, laying the field out again and restarting its
  // caret, so the caret never blinked while the window under the palette kept drawing.
  @State private var text: String

  init(
    state: PaletteState,
    room: CGSize,
    keyboard: CGFloat = .zero,
    start: CGFloat = .zero,
    fold: CGFloat? = nil,
    leaves: Bool = false,
    keysAfter: Wait? = nil,
    send: @escaping (PaletteEvent) -> Void
  ) {
    self.state = state
    self.room = room
    self.keyboard = keyboard
    self.start = start
    self.fold = fold
    self.leaves = leaves
    self.keysAfter = keysAfter
    self.send = send
    _text = State(initialValue: state.query)
  }

  var body: some View {
    VStack(spacing: .zero) {
      header
        .padding(PaletteLayout.inset)
      rows
        .frame(minHeight: min(rowsWanted, PaletteLayout.least), maxHeight: min(rowsWanted, place.rows))
      if !state.hints.isEmpty, !typeSize.isAccessibilitySize {
        Divider()
        footer
      }
    }
    .frame(width: place.width)
    // The shadow is the card's own shape's: on the whole, each word casts one too.
    .background {
      shape.fill(Colors.paletteCard)
        .elevation(.raised)
    }
    .overlay {
      shape.strokeBorder(Colors.groupStroke)
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel(state.title)
    .accessibilityAddTraits(.isModal)
    .accessibilityAction(.escape) { send(.close) }
    .frame(maxHeight: place.height, alignment: .top)
    .padding(.top, place.top)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    .background {
      EscapeKey(title: state.close) { send(.escape) }
    }
    .onAppear {
      if keysAfter == nil {
        takeKeys()
      }
    }
    .task(id: leaves) {
      if let keysAfter, await keysAfter.lasts() {
        takeKeys()
      }
    }
    .onChange(of: leaves) { _, leaves in
      coverLeft = leaves ? keyboard : nil
      // Nothing in it keeps the keys as it goes: UIKit's focus, asking a field or a list already removed for them
      // after a commit, crashes.
      if leaves {
        focus = nil
      } else if keysAfter == nil {
        // Opened again before it went.
        takeKeys()
      }
    }
    .onChange(of: state.typing) { _, typing in
      if typing {
        focus = .field
      }
    }
    .onChange(of: text) { _, typed in
      if typed != state.query {
        send(.query(typed))
      }
    }
    .onChange(of: state.query) { _, query in
      if query != text {
        text = query
      }
    }
    .onChange(of: state.awaitsIcon, initial: true) { _, thing in
      if let thing {
        send(.wantsIcon(thing))
      }
    }
    .onChange(of: focus) { _, now in
      let typing = now == .field
      if typing != state.typing, !leaves {
        send(.typing(typing))
      }
    }
  }

  // Its field takes the keys, or its list; never as it goes.
  private func takeKeys() {
    if !leaves {
      focus = state.typing ? .field : .list
    }
  }

  // Where the panel stands in the room, and how tall it and its rows may stand.
  private var place: (top: CGFloat, width: CGFloat, height: CGFloat, rows: CGFloat) {
    PaletteLayout.panel(room: room, keyboard: coverLeft ?? keyboard, width: wideWidth, past: start, over: fold)
  }

  // Whether the groups' names show; one that says why its rows can't run keeps its own.
  private var named: Bool {
    !(state.softKeyboard && PaletteLayout.crowded(room))
  }

  private var compact: Bool {
    PaletteLayout.compact(room.width)
  }

  private var radius: CGFloat {
    compact ? PaletteLayout.compactRadius : PaletteLayout.radius
  }

  private var shape: RoundedRectangle {
    RoundedRectangle(cornerRadius: radius, style: .continuous)
  }

  // Inside the panel, concentric with it: the field's corners and the highlight's.
  private var innerRadius: CGFloat {
    radius - PaletteLayout.inset
  }

  // How tall the rows stand with room for them all, or the line saying nothing matches.
  private var rowsWanted: CGFloat {
    max(rowsHeight, state.empty == nil ? .zero : PaletteLayout.noMatch)
  }

  private var header: some View {
    HStack(spacing: PaletteLayout.inset) {
      HStack(spacing: PaletteLayout.rowGap) {
        PaletteSymbol(name: Self.searchSymbol, style: Colors.secondaryLabel)
          .dynamicTypeSize(...PaletteLayout.largestSymbolType)
        TextField(PaletteLayout.shortens(room.width, at: typeSize) ? state.shortPrompt : state.prompt, text: $text)
          .textFieldStyle(.plain)
          .font(Typography.body)
          .focused($focus, equals: .field)
          .autocorrectionDisabled()
          #if os(iOS)
            .textInputAutocapitalization(.never)
            .submitLabel(.go)
          #endif
          .onSubmit { send(.runChosen) }
          .onKeyPress(phases: [.down, .repeat]) { press in
            handle(press, inField: true)
          }
        if !state.query.isEmpty {
          Button {
            send(.query(""))
          } label: {
            Image(systemName: Self.clearSymbol)
              .font(Typography.body)
              .foregroundStyle(Colors.secondaryLabel)
              .contentShape(ControlTouch.mark)
          }
          .buttonStyle(.plain)
          .dynamicTypeSize(...PaletteLayout.largestSymbolType)
          .accessibilityLabel(state.clear)
        }
      }
      .padding(.horizontal, PaletteLayout.rowInset)
      .frame(minHeight: field)
      .background(Colors.fill, in: RoundedRectangle(cornerRadius: innerRadius, style: .continuous))
      if compact {
        PaletteCloseButton(title: state.close) { send(.close) }
          .dynamicTypeSize(...PaletteLayout.largestSymbolType)
      }
    }
  }

  // The rows, the lit one kept in sight, never easing: a keyboard's move answers at once.
  private var rows: some View {
    ScrollViewReader { proxy in
      ScrollView {
        list
          .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.height
          } action: { height in
            rowsHeight = height
          }
      }
      .scrollIndicators(.hidden)
      .scrollBounceBehavior(.basedOnSize)
      .overlay {
        empty
      }
      .focusable()
      .focused($focus, equals: .list)
      .focusEffectDisabled()
      .onKeyPress(phases: [.down, .repeat]) { press in
        handle(press, inField: false)
      }
      .onChange(of: state.scrollTarget, initial: true) { _, target in
        target.map { proxy.scrollTo($0) }
      }
      .onChange(of: rowsHeight) { _, _ in
        state.scrollTarget.map { proxy.scrollTo($0) }
      }
    }
  }

  private var list: some View {
    VStack(alignment: .leading, spacing: .zero) {
      ForEach(state.sections) { section in
        if let title = section.title, named || section.reason != nil {
          heading(title, reason: section.reason)
        }
        ForEach(section.rows) { row in
          PaletteRowView(
            row: row,
            lit: state.lit == row.action,
            saysWhy: section.reason == nil,
            radius: innerRadius
          ) {
            send(.run(row.action))
          }
          .equatable()
          .id(row.action)
        }
      }
    }
    .padding(.horizontal, PaletteLayout.inset)
    .padding(.bottom, PaletteLayout.inset)
    // With no row in it too: it had no width then, and nor did the line over it that nothing matches.
    .frame(maxWidth: .infinity)
  }

  // A section's title, at the names' edge, and under it why none of its rows can run, once.
  private func heading(_ title: String, reason: String?) -> some View {
    VStack(alignment: .leading, spacing: Spacing.xxs) {
      Text(title)
        .font(Typography.section)
        .foregroundStyle(Colors.secondaryLabel)
        .accessibilityAddTraits(.isHeader)
      if let reason {
        Text(reason)
          .font(Typography.caption)
          .foregroundStyle(Colors.secondaryLabel)
      }
    }
    .fixedSize(horizontal: false, vertical: true)
    .padding(.leading, PaletteLayout.rowInset)
    .padding(.top, PaletteLayout.headingAbove)
    .padding(.bottom, PaletteLayout.headingUnder)
  }

  // What shows in the list's place when no row matches.
  @ViewBuilder private var empty: some View {
    if let empty = state.empty {
      Text(empty)
        .font(Typography.body)
        .foregroundStyle(Colors.secondaryLabel)
        .multilineTextAlignment(.center)
        .padding(Spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .allowsHitTesting(false)
    }
  }

  // The keys, as caps at the trailing end; one under another where they don't fit on one line.
  private var footer: some View {
    ViewThatFits(in: .horizontal) {
      HStack(spacing: PaletteLayout.hintGap) {
        Spacer(minLength: .zero)
        hintViews
      }
      .lineLimit(1)
      VStack(alignment: .trailing, spacing: Spacing.xs) {
        hintViews
      }
      .frame(maxWidth: .infinity, alignment: .trailing)
    }
    .font(Typography.caption)
    .foregroundStyle(Colors.secondaryLabel)
    .padding(.horizontal, PaletteLayout.inset + PaletteLayout.rowInset)
    .padding(.vertical, Spacing.s)
    .frame(minHeight: PaletteLayout.footer)
  }

  private var hintViews: some View {
    ForEach(state.hints, id: \.self) { hint in
      PaletteHintView(hint: hint)
    }
  }

  // A key pressed where the palette has the keys: what it does by its rule, else left to the field or the list.
  private func handle(_ press: KeyPress, inField: Bool) -> KeyPress.Result {
    let key = PaletteKey(
      name: Self.name(press.key),
      characters: press.characters,
      command: press.modifiers.contains(.command),
      controlOrOption: !press.modifiers.isDisjoint(with: [.control, .option]),
      repeated: press.phase == .repeat
    )
    guard let events = PaletteKeyRule.events(key, inField: inField, query: state.query) else {
      return .ignored
    }
    events.forEach(send)
    return .handled
  }

  private static func name(_ key: KeyEquivalent) -> PaletteKey.Name {
    switch key {
    case .upArrow: .up
    case .downArrow: .down
    case .return: .enter
    case .escape: .escape
    case .tab: .tab
    case .delete: .delete
    default: .other
    }
  }

  private static let searchSymbol = "magnifyingglass"
  private static let clearSymbol = "xmark.circle.fill"
}

#if DEBUG
  #Preview("On a wide room, opened with ⌘K") {
    CommandPalette(state: PreviewStates.paletteTyping, room: CGSize(width: 820, height: 1_000)) { _ in }
  }

  #Preview("On a phone, searching") {
    CommandPalette(state: PreviewStates.paletteSearching, room: CGSize(width: 402, height: 500)) { _ in }
  }

  #Preview("Watching, a section greyed") {
    LightAndDark {
      CommandPalette(state: PreviewStates.paletteWatching, room: CGSize(width: 402, height: 700)) { _ in }
    }
  }
#endif
