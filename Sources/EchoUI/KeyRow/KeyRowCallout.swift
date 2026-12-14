import SwiftUI

/// A pressed key's callout above it on the keys row: its glyph and its name, as "⌥ Option" or "esc Escape", so a key
/// under the finger is still known, as the keys of the system's own keyboard show theirs; its word alone where the name
/// says no more, as "tab"; a command's keys after its name, as "Undo ⌘Z".
struct KeyRowCallout: View {
  let cap: KeyRowCap

  var body: some View {
    HStack(spacing: Spacing.xs) {
      KeyRowGlyph(face: cap.face)
      if let name = cap.calloutName {
        Text(name)
          .font(Typography.rowCallout)
      }
      if let keys = cap.keys {
        Text(keys)
          .font(Typography.rowCallout)
          .foregroundStyle(.secondary)
      }
    }
    .lineLimit(1)
    .fixedSize()
    .padding(KeyRowLayout.calloutPadding)
    .glassCard(radius: KeyRowLayout.calloutCorner)
  }
}

#if DEBUG
  #Preview("A glyph and its name, a word and its name, a word alone, and a command with its keys") {
    VStack(spacing: Spacing.s) {
      ForEach([KeyRowKey.option, .escape, .tab, .macCommand(.undo)], id: \.self) { key in
        KeyRowCallout(cap: PreviewStates.keyRowCap(key))
      }
    }
    .padding(Spacing.l)
    .background(PreviewStates.wallpaper)
  }
#endif
