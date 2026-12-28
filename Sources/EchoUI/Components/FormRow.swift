import SwiftUI

/// One row of a ``FormGroup``: a tile, a name with one line under it, and a control at the end, in the group's look.
/// Its name is words, in the look's type, or a view that takes the row's room, such as a field to type in. Its tile is
/// the look's, a device's own, or a section's icon in its own look, as on Settings' first page on iOS; in a group that
/// leads with symbols, a symbol alone.
/// Where text grows, the tile grows with it, less than the words; at an accessibility size, or at any size where the
/// control is as wide as its words, the control goes under the name where the two don't fit side by side, so neither
/// breaks inside a word.
struct FormRow<Name: View, Trailing: View>: View {
  var symbol: String?
  /// The icon's look, for a section's icon of its own; nil for the look's tile.
  var icon: TileLook?
  /// The colour of a setting's icon; nil for the look's tile. Drawn only where the look has icons.
  var tint: RowTint?
  /// Whether the symbol is a device's, as a Mac's, which keeps a tile of its own: round where a setting's is an icon,
  /// and the home's square one on a page.
  var isDevice = false
  var detail: String?
  /// The dot before the line under the name, if any, as a Mac's state has.
  var dot: Color?
  /// Whether the device is out of reach: its symbol and its name are drawn quieter, and its line and control are not.
  var isDimmed = false
  /// Whether the line under the name says something is off, drawn in the label's colour rather than quietly.
  var detailIsWarning = false
  /// A rarer fix, under the line.
  var hint: String?
  @ViewBuilder let name: Name
  @ViewBuilder let trailing: Trailing
  /// Whether the control is as wide as its words (``endingWide()``).
  private var endsWide = false
  /// Whether the control says the row's words for VoiceOver (``spokenByControl()``).
  private var controlSpeaks = false
  /// Whether the row leads somewhere, a chevron at its end (``leadingOn()``).
  private var leadsOn = false
  /// What the symbol that shares the row's link says to VoiceOver, at the row's end; nil for none (``sharing(_:)``).
  private var shares: String?
  @Environment(\.formLook) private var look
  @Environment(\.rowsLead) private var lead
  @Environment(\.dynamicTypeSize) private var textSize
  // How much the tile and its symbol grow with text where text grows.
  @ScaledMetric(relativeTo: FormLook.tileGrowth) private var tileScale: CGFloat = 1

  var body: some View {
    HStack(spacing: Spacing.s) {
      HStack(spacing: look.tileGap) {
        if let symbol {
          tile(symbol)
        }
        if controlMayGoUnder {
          BesideOrUnderLayout(gap: look.tileGap, spacing: Spacing.s) {
            spokenWords
            trailing
          }
        } else {
          // One gap between the name and the control, not the row's gap on each side of a spacer as well, so a short
          // name keeps its word whole beside a wide menu.
          HStack(spacing: 0) {
            spokenWords
            Spacer(minLength: look.tileGap)
            trailing
          }
        }
      }
      if leadsOn {
        RowChevron()
          .dynamicTypeSize(...ControlLayout.chevronLargestText)
      }
      if let shares {
        Image(systemName: "square.and.arrow.up")
          .font(Typography.rowValue)
          .foregroundStyle(Colors.secondaryLabel)
          .dynamicTypeSize(...ControlLayout.chevronLargestText)
          .accessibilityLabel(shares)
      }
    }
    .padding(look.rowInset)
    .frame(minHeight: look.rowHeight)
    .accessibilityElement(children: .contain)
  }

  // A symbol alone, where its group's rows lead with one; a section's icon in its own look; a device's square tile,
  // where the look has one; its round tile, where a setting's is an icon; a setting's icon in its colour; or a
  // symbol on a circle.
  @ViewBuilder private func tile(_ symbol: String) -> some View {
    if lead == .symbol {
      DeviceSymbol(name: symbol)
        .font(.system(size: ControlLayout.rowSymbol * tileScale))
        .foregroundStyle(Colors.secondaryLabel)
        .frame(width: look.tile * tileScale)
        .accessibilityHidden(true)
    } else if let icon {
      IconTile(symbol: symbol, look: icon, side: IconLayout.icon * tileScale)
    } else if isDevice, let square = look.deviceSquare {
      Tile(
        symbol: symbol,
        side: look.deviceTile * tileScale,
        iconSize: square.icon * tileScale,
        shape: .square,
        corner: square.corner,
        foreground: deviceInk
      )
    } else if isDevice && look.hasIcons {
      Tile(
        symbol: symbol,
        side: look.deviceTile * tileScale,
        iconSize: look.deviceTile * FormLook.deviceSymbolShare * tileScale,
        shape: .circle,
        foreground: deviceInk
      )
    } else if let tint, look.hasIcons {
      IconTile(symbol: symbol, look: tint.tile, side: look.tile * tileScale)
    } else {
      Tile(
        symbol: symbol,
        side: look.tile * tileScale,
        iconSize: ControlLayout.formTileIcon * tileScale,
        foreground: deviceInk
      )
    }
  }

  private var deviceInk: Color {
    isDimmed ? Colors.resting : Colors.label
  }

  private var spokenWords: some View {
    words
      .accessibilityHidden(while: controlSpeaks)
  }

  private var words: some View {
    VStack(alignment: .leading, spacing: look.detailGap) {
      name
        .font(look.name)
        // `.primary` is the row's own colour, as the red of one that can't be undone.
        .foregroundStyle(isDimmed ? AnyShapeStyle(Colors.secondaryLabel) : AnyShapeStyle(.primary))
      if let detail {
        StateLine(detail: detail, dot: dot)
          .font(look.detail)
          .foregroundStyle(detailIsWarning ? Colors.label : Colors.secondaryLabel)
          .fixedSize(horizontal: false, vertical: true)
      }
      if let hint {
        Text(hint)
          .font(look.detail)
          .foregroundStyle(Colors.secondaryLabel)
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

  /// The row leading somewhere, as to a page or to where its value is typed: a chevron stands at its end whatever goes
  /// under its name, and grows only as far as it leaves the name its room.
  func leadingOn() -> Self {
    var row = self
    row.leadsOn = true
    return row
  }

  /// The row sharing a link: the system's symbol stands at its end whatever goes under its name.
  ///
  /// - Parameter label: What the symbol says to VoiceOver.
  /// - Returns: The row.
  func sharing(_ label: String) -> Self {
    var row = self
    row.shares = label
    return row
  }

  /// The row with its words left to its control, which says them itself (``SwiftUI/View/rowSpoken(_:detail:)``), so
  /// VoiceOver comes to the row once.
  func spokenByControl() -> Self {
    var row = self
    row.controlSpeaks = true
    return row
  }
}

extension FormRow where Trailing == EmptyView {
  /// A row with nothing at its end, such as one whose name is a field that takes the row's room.
  init(symbol: String? = nil, isDevice: Bool = false, @ViewBuilder name: () -> Name) {
    self.init(symbol: symbol, isDevice: isDevice, name: name) {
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
    isDimmed: Bool = false,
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
      isDimmed: isDimmed,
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
  #Preview("With a tile and a switch, on the main window's card") {
    @Previewable @State var on = true
    let share = PreviewStates.pairAlso.share
    FormRow(symbol: share.symbol, isDevice: true, title: share.title, detail: share.detail) {
      Toggle(share.title, isOn: $on)
        .labelsHidden()
        .toggleStyle(.switch)
        .controlSize(.small)
    }
    .frame(width: PreviewStates.formWidth)
  }

  #Preview("Off, with a hint, in the Mac's Settings") {
    let row = PreviewStates.accessibilityTurnedDown
    FormRow(title: row.title, detail: row.detail, detailIsWarning: true, hint: row.hint) {
      Button("Allow…") {}
        .buttonStyle(.capsule)
    }
    .environment(\.formLook, .settings)
    .sampleSettings()
  }
#endif
