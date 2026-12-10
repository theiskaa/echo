import SwiftUI

/// A pressed key's callout above it on the keys row: its glyph and its name, as "⌥ Option" or "esc Escape", so a key
/// under the finger is still known, as the keys of the system's own keyboard show theirs.
struct KeyRowCallout: View {
  let cap: KeyRowCap

  var body: some View {
    HStack(spacing: Spacing.xs) {
      KeyRowGlyph(face: cap.face)
      Text(cap.name)
        .font(Typography.rowCallout)
    }
    .lineLimit(1)
    .fixedSize()
    .padding(KeyRowLayout.calloutPadding)
    .glassCard(radius: KeyRowLayout.calloutCorner)
  }
}
