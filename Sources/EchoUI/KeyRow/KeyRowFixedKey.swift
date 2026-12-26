import SwiftUI

/// A key standing in its own cell on the keys row's cards or on the rail, as its cap says: the arrows' joystick, lit
/// with the beat, or a key that presses as a real key (``KeyRowKeyFace``); All Keys opens the list of every key from
/// itself (``AllKeysPlace``), every key but the joystick dims while a finger holds it, and More wears its dot while a
/// latched modifier of the person's keys is out of sight (``KeyRowState/marksMore``). A key with no cap draws nothing.
struct KeyRowFixedKey: View {
  let state: KeyRowState
  let key: KeyRowKey
  /// The cell across.
  let width: CGFloat
  /// The cell's height.
  let height: CGFloat
  /// How far its face stands off its cell's middle, toward its group (``KeyRowGroups``).
  var shift = CGFloat.zero
  /// The key's whole size across, where the cell is laid out narrower or wider than its face; nil for the cell's.
  var full: CGFloat?
  /// Where the key's press waits for the lift or the hold, in lines that scroll; nil where it presses at once.
  var waiting: KeyRowWaiting?
  /// Whether a finger holds the arrows' joystick.
  let arrowsHeld: Bool
  let send: (KeyRowEvent) -> Void
  @Environment(KeyRowBeat.self) private var beat: KeyRowBeat?

  var body: some View {
    if let cap = state.cap(for: key) {
      face(cap)
        .anchorPreference(key: AllKeysPlace.self, value: .bounds) { key == .allKeys ? $0 : nil }
        .opacity(arrowsHeld && key != .arrows ? KeyRowLayout.dimmedWhileHeld : 1)
        .modifier(KeyRowDot(shows: key == .more && state.marksMore))
    }
  }

  @ViewBuilder private func face(_ cap: KeyRowCap) -> some View {
    switch cap.face {
    case .arrows:
      ArrowJoystickFace(cap: cap, width: width, height: height, lit: beat?.lit, send: send)
    case .word, .symbol, .pageArrow, .more:
      KeyRowKeyFace(
        cap: cap,
        width: width,
        height: height,
        full: full,
        shift: shift,
        panel: state.panel != nil,
        waiting: waiting,
        send: send
      )
    }
  }
}

#if DEBUG
  #Preview("The arrows, All Keys and More, at rest and while the arrows are held") {
    VStack(spacing: Spacing.l) {
      ForEach([false, true], id: \.self) { held in
        HStack(spacing: .zero) {
          ForEach([KeyRowKey.arrows, .allKeys, .more], id: \.self) { key in
            KeyRowFixedKey(
              state: PreviewStates.keyRowLatched,
              key: key,
              width: KeyRowFit.cell(KeyRowLayout.key),
              height: KeyRowFit.key(KeyRowLayout.key),
              arrowsHeld: held
            ) { _ in }
          }
        }
      }
    }
    .sampleOver(PreviewStates.wallpaper)
  }
#endif
