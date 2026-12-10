import SwiftUI

/// One row of a ``FormGroup``: a tile, a name with one line under it, and a control at the end, in the group's look.
/// Its name is words, or a view that takes the row's room, such as a field to type in. Its tile is the look's, or, in
/// a colour of its own, a square with the symbol filled in white, as on Settings' first page on iOS. Where text grows,
/// the tile grows with it, less than the words; at an accessibility size the control goes under the name where the two
/// don't fit side by side, so neither breaks inside a word.
struct FormRow<Name: View, Trailing: View>: View {
  let symbol: String?
  /// The tile's colour, for a square tile of its own; nil for the look's tile.
  let tint: Color?
  let detail: String?
  /// The dot before the line under the name, if any, as a Mac's state has.
  let dot: Color?
  /// Whether the line under the name says something is off, drawn in the label's colour rather than quietly.
  let detailIsWarning: Bool
  /// A rarer fix, quieter still, under the line.
  let hint: String?
  let name: Name
  let trailing: Trailing
  /// Whether the line under the name stays on one line (``detailInOneLine(_:)``).
  private var detailIsOneLine = false
  @Environment(\.formLook) private var look
  @Environment(\.dynamicTypeSize) private var textSize
  // How much the tile and its symbol grow with text where text grows.
  @ScaledMetric(relativeTo: FormLook.tileGrowth) private var tileScale: CGFloat = 1

  init(
    symbol: String? = nil,
    tint: Color? = nil,
    detail: String? = nil,
    dot: Color? = nil,
    detailIsWarning: Bool = false,
    hint: String? = nil,
    @ViewBuilder name: () -> Name,
    @ViewBuilder trailing: () -> Trailing
  ) {
    self.symbol = symbol
    self.tint = tint
    self.detail = detail
    self.dot = dot
    self.detailIsWarning = detailIsWarning
    self.hint = hint
    self.name = name()
    self.trailing = trailing()
  }

  var body: some View {
    HStack(spacing: FormLook.rowGap) {
      if let symbol {
        tile(symbol)
      }
      if controlMayGoUnder {
        BesideOrUnderLayout(gap: FormLook.rowGap, spacing: Spacing.s) {
          words
          trailing
        }
      } else {
        words
        Spacer(minLength: Spacing.s)
        trailing
      }
    }
    .padding(look.rowInset)
    .frame(minHeight: look.rowHeight)
    .accessibilityElement(children: .contain)
  }

  // The look's tile, or a square in the row's own colour with the symbol filled in white.
  @ViewBuilder private func tile(_ symbol: String) -> some View {
    if let tint {
      Tile(
        symbol: symbol,
        side: look.tile * tileScale,
        iconSize: ControlLayout.formTileIcon * tileScale,
        shape: .square,
        background: tint,
        foreground: Palette.onAccent
      )
      .symbolVariant(.fill)
    } else {
      Tile(
        symbol: symbol,
        side: look.tile * tileScale,
        iconSize: ControlLayout.formTileIcon * tileScale,
        shape: look.tileShape
      )
    }
  }

  private var words: some View {
    VStack(alignment: .leading, spacing: look.detailGap) {
      name
      if let detail {
        StateLine(detail: detail, dot: dot)
          .font(look.detail)
          .foregroundStyle(detailIsWarning ? HierarchicalShapeStyle.primary : .secondary)
          .lineLimit(detailIsOneLine ? 1 : nil)
          .minimumScaleFactor(detailIsOneLine ? Typography.oneLineLeastScale : 1)
          .truncationMode(detailIsOneLine ? .middle : .tail)
          .fixedSize(horizontal: false, vertical: true)
      }
      if let hint {
        Text(hint)
          .font(look.detail)
          .foregroundStyle(.tertiary)
          .fixedSize(horizontal: false, vertical: true)
      }
    }
  }

  // At an accessibility size a name and a control beside it often don't both fit, and the name would break inside a
  // word, so there the control goes under the name where the two don't fit whole on one line. At other sizes, and on
  // the Mac, where text keeps its size, it stays beside, and a long name wraps between its words.
  private var controlMayGoUnder: Bool {
    ControlLayout.growsWithText && textSize.isAccessibilitySize
  }

  /// The row with the line under its name on one line, smaller where it doesn't fit, then shortened in its middle: an
  /// address's line, which has no spaces to break at.
  func detailInOneLine(_ oneLine: Bool) -> Self {
    var row = self
    row.detailIsOneLine = oneLine
    return row
  }
}

extension FormRow where Trailing == EmptyView {
  /// A row with nothing at its end, such as one whose name is a field that takes the row's room.
  init(
    symbol: String? = nil,
    tint: Color? = nil,
    detail: String? = nil,
    dot: Color? = nil,
    detailIsWarning: Bool = false,
    hint: String? = nil,
    @ViewBuilder name: () -> Name
  ) {
    self.init(
      symbol: symbol,
      tint: tint,
      detail: detail,
      dot: dot,
      detailIsWarning: detailIsWarning,
      hint: hint,
      name: name
    ) {
      EmptyView()
    }
  }
}

extension FormRow where Name == Text {
  /// A row with its name in words.
  init(
    symbol: String? = nil,
    tint: Color? = nil,
    title: String,
    detail: String? = nil,
    dot: Color? = nil,
    detailIsWarning: Bool = false,
    hint: String? = nil,
    @ViewBuilder trailing: () -> Trailing
  ) {
    self.init(symbol: symbol, tint: tint, detail: detail, dot: dot, detailIsWarning: detailIsWarning, hint: hint) {
      Text(title)
        .font(Typography.name)
    } trailing: {
      trailing()
    }
  }
}

#if DEBUG
  #Preview("With a tile and a switch, on the window and on the card") {
    @Previewable @State var on = true
    let share = PreviewStates.setup.share
    VStack(spacing: 0) {
      ForEach([FormLook.window, .card], id: \.self) { look in
        FormRow(symbol: PreviewStates.setup.shareSymbol, title: share.title, detail: share.detail) {
          Toggle(share.title, isOn: $on)
            .labelsHidden()
            .toggleStyle(.switch)
            .controlSize(.small)
        }
        .environment(\.formLook, look)
        .frame(width: SettingsLayout.setupWidth)
      }
    }
  }

  #Preview("Off, with a hint") {
    let row = PreviewStates.accessibilityTurnedDown
    FormRow(symbol: row.symbol, title: row.title, detail: row.detail, detailIsWarning: true, hint: row.hint) {
      Button("Allow…") {}
        .buttonStyle(.capsule)
    }
    .frame(width: SettingsLayout.setupWidth)
  }
#endif
