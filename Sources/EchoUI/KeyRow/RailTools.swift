import SwiftUI

/// The keys' tools standing at the foot of the tools' rail beside a sideways picture, under the thumb the keys' rail
/// leaves free (``RailKeys``): one card, a key to a line, top to bottom Actions where the row holds it, More, the
/// arrows and the on-screen keyboard's key, a circle where one stands alone. More swaps the keys on the keys' rail
/// (``KeyRail``) for the shortcut keys, and All Keys takes Actions' place while they show, which opens the list of
/// every key from itself (``AllKeysAnchor``). None of them scrolls: where the rail's room is less than a key's height
/// each, they share it (``KeyRowFit/tools(height:key:lines:)``). While a finger holds the joystick the others dim;
/// while input doesn't go to the Mac they are dimmed and take no touch, a finger on the card only told
/// (``KeyRowDimmedTouch``).
struct RailTools: View {
  let state: KeyRowState
  /// Whether a finger holds the arrows' joystick.
  let arrowsHeld: Bool
  let send: (KeyRowEvent) -> Void
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var scaled = KeyRowLayout.key

  var body: some View {
    // The room the rail leaves its tools, which their lines share.
    GeometryReader { room in
      card(line: KeyRowFit.tools(height: room.size.height, key: scaled, lines: cells.count))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }
    .disabled(!state.isEnabled)
    .animation(Motion.strong(Motion.crossFade), value: arrowsHeld)
    .dynamicTypeSize(...KeyRowLayout.largestText)
    .animation(Motion.keysSwap, value: state.swapped)
    .animation(Motion.strong(Motion.crossFade), value: state.isEnabled)
  }

  private func card(line: CGFloat) -> some View {
    VStack(spacing: .zero) {
      ForEach(cells.indices, id: \.self) { index in
        RailKey(
          cell: cells[index],
          state: state,
          width: KeyRowFit.key(scaled),
          height: line,
          arrowsHeld: arrowsHeld,
          send: send
        )
      }
    }
    .padding(KeyRowLayout.padding)
    .glassCard(radius: KeyRowFit.height(key: scaled) / 2)
    .modifier(KeyRowDimmedTouch(send: send))
  }

  private var cells: [RailCell] {
    RailKeys.cards(left: state.left, middle: state.middle, shortcuts: state.shortcuts, right: state.right).tools
  }
}

#if DEBUG
  #Preview("The person's keys, the shortcut keys and a hardware keyboard, light and dark") {
    LightAndDark {
      HStack(alignment: .bottom, spacing: Spacing.l) {
        ForEach(PreviewStates.railRows.indices, id: \.self) { index in
          RailTools(state: PreviewStates.railRows[index], arrowsHeld: false) { _ in }
            .frame(width: RailLayout.width(key: KeyRowLayout.key), height: 240)
        }
      }
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
