import SwiftUI

/// One row of a ``FormGroup``: a tile, a name with one line under it, and a control at the end, in the group's look.
/// Its name is words, in the look's type, or a view that takes the row's room, such as a field to type in. Its tile is
/// the look's, a device's own, or a section's icon in its own look, as on Settings' first page on iOS.
/// Where text grows, the tile grows with it, less than the words; at an accessibility size, or at any size where the
/// control is as wide as its words, the control goes under the name where the two don't fit side by side, so neither
/// breaks inside a word.
struct FormRow<Name: View, Trailing: View>: View {
  var symbol: String?
  /// The icon's look, for a section's icon of its own; nil for the look's tile.
  var icon: TileLook?
  /// The colour of a setting's icon where it has one of its own, as a permission's; nil for the quiet grey. Drawn
  /// only where the look's tile is a setting's icon.
  var tint: RowTint?
  /// Whether the symbol is a device's, as a Mac's, which keeps a tile of its own: round where a setting's is an icon,
  /// and the home's square one on a page.
  var isDevice = false
  var detail: String?
  /// The dot before the line under the name, if any, as a Mac's state has.
  var dot: Color?
  /// Whether the line under the name says something is off, drawn in the label's colour rather than quietly.
  var detailIsWarning = false
  /// A rarer fix, quieter still, under the line.
  var hint: String?
  @ViewBuilder let name: Name
  @ViewBuilder let trailing: Trailing
  /// Whether the line under the name stays on one line (``detailInOneLine(_:)``).
  private var detailIsOneLine = false
  /// Whether the control is as wide as its words (``endingWide()``).
  private var endsWide = false
  @Environment(\.formLook) private var look
  @Environment(\.dynamicTypeSize) private var textSize
  // How much the tile and its symbol grow with text where text grows.
  @ScaledMetric(relativeTo: FormLook.tileGrowth) private var tileScale: CGFloat = 1

  var body: some View {
    HStack(spacing: look.tileGap) {
      if let symbol {
        tile(symbol)
      }
      if controlMayGoUnder {
        BesideOrUnderLayout(gap: look.tileGap, spacing: Spacing.s) {
          words
          trailing
        }
      } else {
        // One gap between the name and the control, not the row's gap on each side of a spacer as well, so a short name
        // keeps its word whole beside a wide menu.
        HStack(spacing: 0) {
          words
          Spacer(minLength: look.tileGap)
          trailing
        }
      }
    }
    .padding(look.rowInset)
    .frame(minHeight: look.rowHeight)
    .accessibilityElement(children: .contain)
  }

  // A section's icon in its own look; a device's square tile, where the look has one; its round tile, where a
  // setting's is an icon; a setting's icon in its colour; or the look's tile.
  @ViewBuilder private func tile(_ symbol: String) -> some View {
    if let icon {
      IconTile(symbol: symbol, look: icon, side: IconLayout.icon * tileScale)
    } else if isDevice, let square = look.deviceSquare {
      Tile(
        symbol: symbol,
        side: look.deviceTile * tileScale,
        iconSize: square.icon * tileScale,
        shape: .square,
        corner: square.corner
      )
    } else if isDevice && look.tileShape == .icon {
      Tile(
        symbol: symbol,
        side: look.deviceTile * tileScale,
        iconSize: look.deviceTile * FormLook.deviceSymbolShare * tileScale,
        shape: .circle
      )
    } else if let tint, look.tileShape == .icon {
      IconTile(symbol: symbol, look: tint.tile, side: look.tile * tileScale)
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
        .font(look.name)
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

  private var controlMayGoUnder: Bool {
    ControlLayout.controlMayGoUnder(at: textSize, wide: endsWide)
  }

  /// The row with its control known to be as wide as its words, a menu that shows its choice or a value, which goes
  /// under the name at every text size where the two don't fit side by side
  /// (``ControlLayout/controlMayGoUnder(at:wide:)``).
  func endingWide() -> Self {
    var row = self
    row.endsWide = true
    return row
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
  init(symbol: String? = nil, @ViewBuilder name: () -> Name) {
    self.init(symbol: symbol, name: name) {
      EmptyView()
    }
  }
}

extension FormRow where Name == Text {
  /// A row with its name in words.
  init(
    symbol: String? = nil,
    icon: TileLook? = nil,
    tint: RowTint? = nil,
    isDevice: Bool = false,
    title: String,
    detail: String? = nil,
    dot: Color? = nil,
    detailIsWarning: Bool = false,
    hint: String? = nil,
    @ViewBuilder trailing: () -> Trailing
  ) {
    self.init(
      symbol: symbol,
      icon: icon,
      tint: tint,
      isDevice: isDevice,
      detail: detail,
      dot: dot,
      detailIsWarning: detailIsWarning,
      hint: hint
    ) {
      Text(title)
    } trailing: {
      trailing()
    }
  }
}

#if DEBUG
  #Preview("With a tile and a switch, on the window and in the Mac's Settings") {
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
