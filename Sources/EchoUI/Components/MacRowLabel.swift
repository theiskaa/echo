import SwiftUI

/// A Mac as the panel and the sidebar both list it: its kind in a round tile, its name, and its state with its dot; an
/// offline one faded. Its name is words, or a field while it is renamed in place; a long one is cut in its middle, as
/// the names of a person's Macs often differ only at their ends.
struct MacRowLabel<Name: View>: View {
  /// The SF Symbol for its kind.
  let symbol: String
  /// What its state line says.
  let detail: String
  /// The dot before the state, if any.
  let dot: Color?
  /// Whether it is drawn faded, as an offline Mac is.
  let isDimmed: Bool
  @ViewBuilder let name: Name

  var body: some View {
    HStack(spacing: ControlLayout.macRowGap) {
      Tile(symbol: symbol, iconSize: ControlLayout.macRowIcon, foreground: isDimmed ? Colors.resting : .primary)
      VStack(alignment: .leading, spacing: Typography.lineGap) {
        name
          .truncationMode(.middle)
        StateLine(detail: detail, dot: dot, dotTransition: AnyTransition(.scale.combined(with: .opacity)))
          .font(Typography.caption)
          .foregroundStyle(Colors.secondaryLabel)
          .contentTransition(.opacity)
      }
      .lineLimit(1)
    }
  }
}

extension MacRowLabel where Name == Text {
  /// A Mac's row with its name in words.
  init(symbol: String, name: String, detail: String, dot: Color?, isDimmed: Bool) {
    self.init(symbol: symbol, detail: detail, dot: dot, isDimmed: isDimmed) {
      Text(name)
        .font(Typography.name)
        .foregroundStyle(isDimmed ? Colors.secondaryLabel : Colors.label)
    }
  }
}

#if DEBUG
  #Preview("Sharing and offline") {
    VStack(alignment: .leading, spacing: Spacing.m) {
      MacRowLabel(symbol: "macstudio", name: "Studio", detail: "Sharing", dot: Colors.live, isDimmed: false)
      MacRowLabel(symbol: "laptopcomputer", name: "Old MacBook Air", detail: "Offline", dot: nil, isDimmed: true)
    }
    .padding()
  }
#endif
