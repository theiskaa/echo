import SwiftUI

/// The keys' tools standing at the foot of the tools' rail beside a sideways picture, under the thumb the keys' rail
/// leaves free (``RailKeys``), its lines level with the keys' across the picture
/// (``KeyRowFit/toolsRise(height:key:lines:spare:)``): one card, a key to a line, top to bottom Actions where the row
/// holds it, More, the arrows and the on-screen keyboard's key, a circle where one stands alone. More swaps the keys on
/// the keys' rail (``KeyRail``) for the shortcut keys, and All Keys takes Actions' place while they show, which opens
/// the list of every key from itself (``AllKeysPlace``). None of them scrolls: where the rail's room is less than a
/// key's height each, they share it (``KeyRowFit/tools(height:key:lines:)``). While a finger holds the joystick the
/// others dim; while input doesn't go to the Mac they are dimmed and take no touch, a finger on the card only told
/// (``KeyRowDimmedTouch``).
struct RailTools: View {
  let state: KeyRowState
  /// How far down the rails the keys' card stands across the picture; at their top unless said.
  var keysTop = CGFloat.zero
  /// Whether a finger holds the arrows' joystick.
  let arrowsHeld: Bool
  let send: (KeyRowEvent) -> Void
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var scaled = KeyRowLayout.key

  var body: some View {
    // The room the rail leaves its tools, which their lines share.
    GeometryReader { room in
      let line = KeyRowFit.tools(height: room.size.height, key: scaled, lines: cells.tools.count)
      card(line: line)
        .padding(.bottom, rise(line: line, foot: room.frame(in: KeyRowLayout.room).maxY, height: room.size.height))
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
      ForEach(cells.tools.indices, id: \.self) { index in
        RailKey(
          cell: cells.tools[index],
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

  // How far over the rails' foot the card stands, its lines so tall in a room of its own `height` tall.
  private func rise(line: CGFloat, foot: CGFloat, height: CGFloat) -> CGFloat {
    KeyRowFit.toolsRise(
      height: foot - keysTop,
      key: scaled,
      lines: cells.keys.count,
      spare: height - KeyRowLayout.padding * 2 - line * CGFloat(cells.tools.count)
    )
  }

  private var cells: RailKeys.Cards {
    RailKeys.cards(left: state.left, middle: state.middle, shortcuts: state.shortcuts, right: state.right)
  }
}

#if DEBUG
  #Preview("The person's keys, the shortcut keys and a hardware keyboard, light and dark") {
    LightAndDark {
      HStack(alignment: .bottom, spacing: Spacing.l) {
        ForEach(PreviewStates.railRows.indices, id: \.self) { index in
          RailTools(state: PreviewStates.railRows[index], arrowsHeld: false) { _ in }
            .coordinateSpace(KeyRowLayout.room)
            .frame(width: RailLayout.width(key: KeyRowLayout.key), height: 240)
        }
      }
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
