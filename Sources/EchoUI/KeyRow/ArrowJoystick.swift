import SwiftUI

/// The four arrows as one joystick, as the keys row draws the arrows' key: a ring, a dot at its middle and an arrowhead
/// toward each edge, the system's own symbol at the size of the row's glyphs and the weight of their strokes. The arrow
/// going lights its arrowhead in the accent, and the dot leans a little toward it; both settle back as it comes up.
struct ArrowJoystick: View {
  /// The arrow going; nil while none is.
  let lit: KeyRowKey?
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var lean = KeyRowLayout.joystickLean

  var body: some View {
    ZStack {
      symbol
        .mask {
          Rectangle()
            .subtracting(dot)
        }
      ForEach(Self.ways, id: \.arrow) { way in
        symbol
          .foregroundStyle(Color.accentColor)
          .mask { ArrowJoystickHead(toward: way.toward) }
          .opacity(way.arrow == lit ? 1 : 0)
      }
      symbol
        .mask { dot }
        .offset(leaning)
    }
    .font(Typography.rowKeyLight)
    .animation(Motion.strong(lit == nil ? Motion.lightOut : Motion.lightIn), value: lit)
  }

  // Each arrow with the way it points from the middle, round from the right as the system's angles go.
  private static let ways: [(arrow: KeyRowKey, toward: Angle)] = [
    (.right, .zero), (.down, .radians(.pi / 2)), (.left, .radians(.pi)), (.up, .radians(-.pi / 2)),
  ]

  private var symbol: some View {
    Image(systemName: KeyRowSymbols.arrows)
  }

  // The dot alone, in the symbol's frame.
  private var dot: some Shape {
    Circle()
      .scale(KeyRowLayout.joystickDot)
  }

  // Toward the arrow going, or nowhere.
  private var leaning: CGSize {
    guard let toward = Self.ways.first(where: { $0.arrow == lit })?.toward else {
      return .zero
    }
    return CGSize(width: cos(toward.radians) * lean, height: sin(toward.radians) * lean)
  }
}

#if DEBUG
  #Preview("At rest, and each arrow going") {
    HStack(spacing: Spacing.l) {
      ArrowJoystick(lit: nil)
      ForEach(PreviewStates.keyRowCap(.arrows).parts, id: \.key) { arrow in
        ArrowJoystick(lit: arrow.key)
      }
    }
    .padding(Spacing.l)
  }
#endif
