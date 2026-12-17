import SwiftUI

/// The command palette: a search field over Echo's own actions, in their sections while nothing is typed and in one
/// list, best first, while something is. One view in two containers: a sheet with All Keys' title, Done and grouped
/// rows, or one card on glass, as Spotlight's: its field flush along its top over a hairline, the rows on one leading
/// edge with it, and the keyboard's hints at its foot. The selected row stands on the accent; a dimmed row says why
/// under its name. Up and Down move the selection, Return runs it, Esc empties the field
/// and then closes, and with the list in front a letter typed starts the search. Opened by the keyboard, or once the
/// field is tapped, the field takes the keys; opened by touch, the list shows whole with no keyboard over it.
struct CommandPalette: View {
  /// Where the keys go in it.
  private enum Focus: Hashable {
    case field
    case list
  }

  let state: PaletteState
  let place: PalettePlace
  /// How tall the card's rows stand at most, which the window's room says (``PaletteLayout/card(room:chrome:)``).
  var cardRows = PaletteLayout.cardRows
  /// Told the card's height but its rows' as it lays out: its field and its hints.
  var chrome: (CGFloat) -> Void = { _ in }
  let send: (PaletteEvent) -> Void
  @FocusState private var focus: Focus?
  // How tall the card's rows stand together, as the list lays them out; as tall as they may be until it has.
  @State private var rowsHeight = PaletteLayout.cardRows

  var body: some View {
    Group {
      switch place {
      case .sheet: sheet
      case .card: card
      }
    }
    .background {
      EscapeKey(title: state.done) { send(.escape) }
    }
    .onAppear {
      focus = state.typing ? .field : .list
    }
    .onChange(of: state.typing) { _, typing in
      if typing {
        focus = .field
      }
    }
    .onChange(of: focus) { _, now in
      let typing = now == .field
      if typing != state.typing {
        send(.typing(typing))
      }
    }
  }

  private var sheet: some View {
    NavigationStack {
      list
        .safeAreaInset(edge: .top, spacing: .zero) {
          field
            .padding(.horizontal, PaletteLayout.sheetMargin)
            .padding(.vertical, Spacing.s)
        }
        .navigationTitle(state.title)
        #if os(iOS)
          .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
          ToolbarItem(placement: .confirmationAction) {
            Button(state.done) { send(.close) }
          }
        }
    }
  }

  private var card: some View {
    VStack(spacing: .zero) {
      field
        .padding(.horizontal, PaletteLayout.cardInset)
      Divider()
      list
        .frame(height: listHeight)
      if !state.hints.isEmpty {
        Divider()
        hints
          .padding(.leading, PaletteLayout.headerInset)
          .padding(.trailing, PaletteLayout.cardInset)
          .padding(.vertical, PaletteLayout.hintsPadding)
      }
    }
    .frame(maxWidth: PaletteLayout.cardWidth)
    .background(Palette.paletteCard, in: cardShape)
    .glassEffect(.regular, in: cardShape)
    .onGeometryChange(for: CGFloat.self) { proxy in
      proxy.size.height
    } action: { height in
      chrome(height - listHeight)
    }
    .accessibilityElement(children: .contain)
    .accessibilityAddTraits(.isModal)
    .accessibilityAction(.escape) { send(.close) }
  }

  // The card's rows: only as tall as the rows shown, or the short line saying none matches, up to what the window
  // gives them, so the card closes up under its field, which stays put. It answers typing at once, never easing.
  private var listHeight: CGFloat {
    guard state.empty == nil else {
      return min(cardRows, PaletteLayout.noMatchHeight)
    }
    return min(cardRows, max(rowsHeight, PaletteLayout.rowHeight))
  }

  private var cardShape: RoundedRectangle {
    RoundedRectangle(cornerRadius: PaletteLayout.cardRadius, style: .continuous)
  }

  // The rows: each section under its title, or the one list while searching, the selected row kept in sight. A letter
  // typed while the list has the keys starts the search.
  private var list: some View {
    ScrollViewReader { proxy in
      styled(
        List {
          ForEach(state.sections) { section in
            Section {
              // On the card a title scrolls with its rows, as a plain list's pinned header would stand over them.
              if place == .card, let title = section.title {
                Text(title)
                  .font(Typography.section)
                  .foregroundStyle(Palette.secondaryLabel)
                  .accessibilityAddTraits(.isHeader)
                  .listRowInsets(headerInsets)
                  .listRowBackground(Color.clear)
                  .listRowSeparator(.hidden)
              }
              ForEach(section.rows) { row in
                PaletteRowView(row: row, selected: state.lit == row.action) { send(.run(row.action)) }
                  .frame(minHeight: rowWords)
                  .listRowInsets(rowInsets)
                  .listRowBackground(rowBackground(selected: state.lit == row.action))
                  .listRowSeparator(place == .card || state.lit == row.action ? .hidden : .automatic)
                  .id(row.action)
              }
            } header: {
              if place == .sheet, let title = section.title {
                Text(title)
              }
            }
            .listSectionSeparator(.hidden)
          }
        }
      )
      .environment(\.defaultMinListRowHeight, leastLine)
      .onScrollGeometryChange(for: CGFloat.self) { geometry in
        geometry.contentSize.height
      } action: { _, height in
        rowsHeight = height
      }
      .overlay {
        empty
      }
      .focusable()
      .focused($focus, equals: .list)
      .focusEffectDisabled()
      .onKeyPress(phases: .down) { press in
        listKey(press)
      }
      // The row lit is in sight as the palette opens, as below disabled rows it may stand past the card's foot, as it
      // moves, and as the card's rows shorten under a keyboard coming up.
      .onChange(of: state.lit, initial: true) { _, lit in
        lit.map { proxy.scrollTo($0) }
      }
      .onScrollGeometryChange(for: CGFloat.self) { geometry in
        geometry.containerSize.height
      } action: { _, _ in
        state.lit.map { proxy.scrollTo($0, anchor: .center) }
      }
    }
  }

  // The list as its container draws it: grouped in a sheet, as All Keys; plain on the card's glass.
  @ViewBuilder private func styled(_ list: some View) -> some View {
    switch place {
    case .sheet:
      #if os(iOS)
        list.listStyle(.insetGrouped)
          .scrollContentBackground(.hidden)
          .contentMargins(.horizontal, PaletteLayout.sheetMargin, for: .scrollContent)
          .contentMargins(.top, state.sections.first?.title == nil ? Spacing.s : .zero, for: .scrollContent)
      #else
        list
      #endif
    case .card:
      list.listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollEdgeEffectHidden(true, for: .top)
        .contentMargins(.vertical, PaletteLayout.listMargin, for: .scrollContent)
    }
  }

  // Inside a row, the field's edges, so the symbols stand under its glyph, the names start where what is typed does,
  // and the keys end under its clear button: on the card from the card's sides, in a sheet from the group's.
  private var rowInsets: EdgeInsets {
    EdgeInsets(
      top: PaletteLayout.cardRowPadding,
      leading: rowInset,
      bottom: PaletteLayout.cardRowPadding,
      trailing: rowInset
    )
  }

  private var rowInset: CGFloat {
    place == .card ? PaletteLayout.cardInset : PaletteLayout.sheetInset
  }

  // A row's words at least: on the card, so a row of one line stands a finger's height with its padding; in a sheet,
  // the list's own least row does.
  private var rowWords: CGFloat {
    place == .card ? PaletteLayout.cardRowWords : .zero
  }

  // The least a line of the list stands: a finger's height in a sheet, as All Keys'; on the card only its own room, so
  // a section's title stands close to its rows.
  private var leastLine: CGFloat {
    place == .card ? PaletteLayout.cardLeastLine : PaletteLayout.rowHeight
  }

  // Round a section's title on the card: at the symbols' edge, as Spotlight's, apart from the rows above it.
  private var headerInsets: EdgeInsets {
    EdgeInsets(
      top: PaletteLayout.headerAbove,
      leading: PaletteLayout.headerInset,
      bottom: PaletteLayout.headerUnder,
      trailing: PaletteLayout.cardInset
    )
  }

  // Behind a row. In a sheet, its group, or the accent filling the row, clipped to the group's corners as a selected
  // cell's. On the card, its glass, or one rounded highlight in the accent, in from the card's sides by as much as its
  // corners are smaller than the card's, and as tall as the row, so the rows above and under never move.
  @ViewBuilder private func rowBackground(selected: Bool) -> some View {
    switch place {
    case .sheet:
      selected ? Color.accentColor : Palette.group
    case .card:
      if selected {
        RoundedRectangle(cornerRadius: PaletteLayout.highlightRadius, style: .continuous)
          .fill(Color.accentColor)
          .padding(.horizontal, PaletteLayout.cardEdge)
      }
    }
  }

  // What shows in the list's place when no row matches, the list keeping its height.
  @ViewBuilder private var empty: some View {
    if let empty = state.empty {
      Text(empty)
        .font(Typography.body)
        .foregroundStyle(Palette.secondaryLabel)
        .multilineTextAlignment(.center)
        .padding(Spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .allowsHitTesting(false)
    }
  }

  // How the keyboard drives it, at the card's foot: what Return and Esc do at the leading end, how it opens while
  // controlling at the trailing one.
  // On one line while they fit, else one under another, as at the accessibility sizes.
  private var hints: some View {
    ViewThatFits(in: .horizontal) {
      HStack(spacing: PaletteLayout.rowGap) {
        ForEach(state.hints.dropLast(), id: \.self) { hint in
          Text(hint)
        }
        Spacer(minLength: Spacing.s)
        if let last = state.hints.last {
          Text(last)
        }
      }
      .lineLimit(1)
      VStack(alignment: .leading, spacing: Spacing.xxs) {
        ForEach(state.hints, id: \.self) { hint in
          Text(hint)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .font(Typography.caption)
    .foregroundStyle(Palette.secondaryLabel)
    .accessibilityElement(children: .combine)
  }

  // The search field: the glyph, what was typed over "Search Actions", and a button that empties it.
  private var field: some View {
    HStack(spacing: PaletteLayout.rowGap) {
      PaletteSymbol(name: Self.searchSymbol, style: Palette.secondaryLabel, font: fieldFont)
      TextField(state.prompt, text: Binding(get: { state.query }, set: { send(.query($0)) }))
        .textFieldStyle(.plain)
        .font(fieldFont)
        .focused($focus, equals: .field)
        .autocorrectionDisabled()
        #if os(iOS)
          .textInputAutocapitalization(.never)
          .submitLabel(.go)
        #endif
        .onSubmit { send(.runChosen) }
        .onKeyPress(phases: .down) { press in
          fieldKey(press)
        }
      if !state.query.isEmpty {
        Button {
          send(.query(""))
        } label: {
          Image(systemName: Self.clearSymbol)
            .font(Typography.body)
            .foregroundStyle(Palette.tertiaryLabel)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(state.clear)
      }
    }
    .padding(.horizontal, fieldInset)
    .frame(minHeight: fieldHeight)
    .background(fieldGround, in: Capsule())
  }

  // The field in its container, its glyph in the rows' symbols' column and the gap after it the rows' own, so what is
  // typed starts where the names do: in a sheet a capsule as wide as the groups, as a search bar, the column as far in
  // as in a row; on the card flush with it, its words larger.
  private var fieldFont: Font {
    place == .card ? Typography.paletteField : Typography.body
  }

  private var fieldInset: CGFloat {
    place == .card ? .zero : PaletteLayout.sheetInset
  }

  private var fieldHeight: CGFloat {
    place == .card ? PaletteLayout.cardFieldHeight : PaletteLayout.fieldHeight
  }

  private var fieldGround: Color {
    place == .card ? Color.clear : Palette.fill
  }

  // A key in the field: the arrows move the selection, Esc empties it or closes, ⌘K closes, Tab stays.
  private func fieldKey(_ press: KeyPress) -> KeyPress.Result {
    if let moved = moved(press) {
      return moved
    }
    if press.key == .tab {
      return .handled
    }
    return .ignored
  }

  // A key with the list in front: as in the field, Return runs the selection, and a letter starts the search.
  private func listKey(_ press: KeyPress) -> KeyPress.Result {
    if let moved = moved(press) {
      return moved
    }
    if press.key == .return {
      send(.runChosen)
      return .handled
    }
    let typed = press.characters
    guard press.modifiers.isDisjoint(with: [.command, .control, .option]),
      let first = typed.first, first.isLetter || first.isNumber || first.isPunctuation
    else {
      return .ignored
    }
    send(.query(state.query + typed))
    send(.typing(true))
    return .handled
  }

  // The keys the field and the list share: Up and Down, Esc, and ⌘K, which closes as it opened.
  private func moved(_ press: KeyPress) -> KeyPress.Result? {
    switch press.key {
    case .downArrow:
      send(.step(1))
      return .handled
    case .upArrow:
      send(.step(-1))
      return .handled
    case .escape:
      send(.escape)
      return .handled
    default:
      guard press.modifiers == .command, press.characters.lowercased() == Self.closeKey else {
        return nil
      }
      send(.close)
      return .handled
    }
  }

  private static let searchSymbol = "magnifyingglass"
  private static let clearSymbol = "xmark.circle.fill"
  private static let closeKey = "k"
}

#if DEBUG
  #Preview("A sheet, opened by touch") {
    CommandPalette(state: PreviewStates.palette, place: .sheet) { _ in }
  }

  #Preview("A card, searching") {
    CommandPalette(state: PreviewStates.paletteSearching, place: .card) { _ in }
      .padding()
  }

  #Preview("A card, watching, rows dimmed") {
    LightAndDark {
      CommandPalette(state: PreviewStates.paletteWatching, place: .card) { _ in }
        .padding()
    }
  }
#endif
