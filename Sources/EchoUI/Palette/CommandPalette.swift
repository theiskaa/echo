import SwiftUI

/// The command palette: a search field over Echo's own actions, in their sections while nothing is typed and in one
/// list, best first, while something is. One view in two containers: a sheet with All Keys' title, Done and grouped
/// rows, or a card on glass, its field at its top and the keyboard's hints at its foot. The selected row stands on the
/// accent; a dimmed row says why under its name. Up and Down move the selection, Return runs it, Esc empties the field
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
  /// How tall the card's rows stand, which the window's room says (``PaletteLayout/card(room:chrome:)``).
  var cardRows = PaletteLayout.cardRows
  let send: (PaletteEvent) -> Void
  @FocusState private var focus: Focus?
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  // How tall the card's rows stand together, as the list lays them out.
  @State private var rowsHeight: CGFloat = .zero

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
            .padding(.horizontal, Spacing.l)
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
        .padding(PaletteLayout.cardInset)
      Divider()
      list
        .frame(height: listHeight)
        .animation(reduceMotion ? nil : Motion.slide, value: listHeight)
      if !state.hints.isEmpty {
        Divider()
        hints
          .padding(.horizontal, PaletteLayout.cardInset)
          .padding(.vertical, Spacing.s)
      }
    }
    .frame(maxWidth: PaletteLayout.cardWidth)
    .background(Palette.paletteCard, in: cardShape)
    .glassEffect(.regular, in: cardShape)
    .accessibilityElement(children: .contain)
    .accessibilityAddTraits(.isModal)
    .accessibilityAction(.escape) { send(.close) }
  }

  // The card's rows: as tall as the window gives them with nothing typed; while searching, only as tall as the rows
  // that match, or the short line saying none does, so the card closes up under its field, which stays put.
  private var listHeight: CGFloat {
    guard !state.query.isEmpty else {
      return cardRows
    }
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
                  .font(Typography.headline)
                  .foregroundStyle(Palette.secondaryLabel)
                  .accessibilityAddTraits(.isHeader)
                  .listRowInsets(headerInsets)
                  .listRowBackground(Color.clear)
                  .listRowSeparator(.hidden)
              }
              ForEach(section.rows) { row in
                PaletteRowView(row: row, selected: state.lit == row.action) { send(.run(row.action)) }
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
      .environment(\.defaultMinListRowHeight, PaletteLayout.rowHeight)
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
          .contentMargins(.top, state.sections.first?.title == nil ? Spacing.s : .zero, for: .scrollContent)
      #else
        list
      #endif
    case .card:
      list.listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollEdgeEffectHidden(true, for: .top)
    }
  }

  // Inside a row: All Keys' in a sheet; on the card, the field's edge, so the symbols stand under its glyph.
  private var rowInsets: EdgeInsets? {
    place == .card
      ? EdgeInsets(
        top: PaletteLayout.cardRowPadding,
        leading: PaletteLayout.cardInset,
        bottom: PaletteLayout.cardRowPadding,
        trailing: PaletteLayout.cardInset
      )
      : nil
  }

  // Round a section's title on the card: at the symbols' edge, as Spotlight's.
  private var headerInsets: EdgeInsets {
    EdgeInsets(top: .zero, leading: PaletteLayout.headerInset, bottom: .zero, trailing: PaletteLayout.cardInset)
  }

  // Behind a row: a sheet's group, or the card's glass, and the selection's rounded highlight over it.
  private func rowBackground(selected: Bool) -> some View {
    ZStack {
      place == .sheet ? Palette.group : Color.clear
      if selected {
        ConcentricRectangle(corners: .concentric(minimum: .fixed(PaletteLayout.highlightRadius)), isUniform: true)
          .fill(Color.accentColor)
          .padding(PaletteLayout.highlightInset)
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
    HStack(spacing: Spacing.s) {
      if place == .card {
        PaletteSymbol(name: Self.searchSymbol, style: Palette.secondaryLabel)
      } else {
        Image(systemName: Self.searchSymbol)
          .font(Typography.body)
          .foregroundStyle(Palette.secondaryLabel)
          .accessibilityHidden(true)
      }
      TextField(state.prompt, text: Binding(get: { state.query }, set: { send(.query($0)) }))
        .textFieldStyle(.plain)
        .font(Typography.body)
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
    .padding(.leading, place == .card ? .zero : PaletteLayout.fieldInset)
    .padding(.trailing, PaletteLayout.fieldInset)
    .frame(minHeight: PaletteLayout.fieldHeight)
    .background(Palette.fill, in: Capsule())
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
