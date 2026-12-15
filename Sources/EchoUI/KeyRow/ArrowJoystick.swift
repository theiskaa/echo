import SwiftUI

/// The four arrows as one joystick, as the keys row draws the arrows' dial (``ArrowDial``): a solid arrowhead toward
/// each edge and a white dot at the middle, drawn from shapes at the size it is given, by its look (``JoystickLook``).
/// The arrow going lights its arrowhead in the accent with an arc on its side. While a finger holds the key the dot is
/// its knob, following the finger on a quick spring and stopping at the rim; with no finger it leans toward the arrow
/// going; it springs back to the middle as the finger lifts, and stays there under Reduce Motion. Increase Contrast
/// draws every arrowhead at full strength.
struct ArrowJoystick: View {
  /// The arrow going; nil while none is.
  let lit: KeyRowKey?
  /// How it is drawn.
  var look = JoystickLook.dial
  /// The knob's lean while a finger holds it (``JoystickLook/knob(_:)``); nil while none does.
  var knob: CGSize?
  @Environment(\.colorSchemeContrast) private var contrast
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    GeometryReader { room in
      drawn(side: min(room.size.width, room.size.height))
        .frame(width: room.size.width, height: room.size.height)
    }
    .aspectRatio(1, contentMode: .fit)
    .animation(Motion.strong(lit == nil ? Motion.lightOut : Motion.lightIn), value: lit)
  }

  // Each arrow with the way it points from the middle, round from the right as the system's angles go.
  private static let ways: [(arrow: KeyRowKey, toward: Angle)] = [
    (.right, .zero), (.down, .radians(.pi / 2)), (.left, .radians(.pi)), (.up, .radians(-.pi / 2)),
  ]

  // The look as drawn: under Increase Contrast, its arrowheads at full strength.
  private var drawnLook: JoystickLook {
    contrast == .increased ? look.contrasted : look
  }

  // The way the arrow going points; nil while none is.
  private var litWay: Angle? {
    Self.ways.first { $0.arrow == lit }?.toward
  }

  private func drawn(side: CGFloat) -> some View {
    ZStack {
      ForEach(Self.ways, id: \.arrow) { way in
        ArrowJoystickHead(toward: way.toward, look: drawnLook)
          .fill(Color.primary.opacity(drawnLook.headInk))
          .opacity(way.arrow == lit ? 0 : 1)
        ArrowJoystickHead(toward: way.toward, look: drawnLook)
          .fill(Color.accentColor)
          .opacity(way.arrow == lit ? 1 : 0)
        ArrowJoystickArc(toward: way.toward, look: drawnLook)
          .stroke(Color.accentColor, style: StrokeStyle(lineWidth: drawnLook.arcWidth * side, lineCap: .round))
          .opacity(way.arrow == lit ? 1 : 0)
      }
      Circle()
        .fill(Palette.joystickDot)
        .overlay {
          Circle()
            .strokeBorder(Color.accentColor.opacity(JoystickLook.dotRingInk), lineWidth: drawnLook.dotRing * side)
            .opacity(lit == nil ? 0 : 1)
        }
        .shadow(color: Palette.shadow.opacity(JoystickLook.dotShadowInk), radius: drawnLook.dotShadow * side)
        .frame(width: drawnLook.dot * side, height: drawnLook.dot * side)
        .offset(dot(side: side))
        .animation(knob == nil ? Motion.knobReturn : Motion.knobFollow, value: knob)
    }
  }

  // Where the dot stands: following the finger while one holds the knob, else leaning toward the arrow going.
  private func dot(side: CGFloat) -> CGSize {
    guard let knob else {
      return drawnLook.leaning(toward: litWay, side: side, moves: !reduceMotion)
    }
    return drawnLook.following(knob, side: side, moves: !reduceMotion)
  }
}

#if DEBUG
  #Preview("At rest, each arrow going, and held, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.l) {
        ArrowJoystick(lit: nil)
        ForEach(PreviewStates.keyRowCap(.arrows).parts, id: \.key) { arrow in
          ArrowJoystick(lit: arrow.key)
        }
        ArrowJoystick(lit: .right, knob: CGSize(width: 1, height: 0))
      }
      .frame(height: KeyRowFit.key(KeyRowLayout.key) * KeyRowLayout.dialScale)
      .padding(Spacing.l)
      .background(PreviewStates.wallpaper)
    }
  }
#endif
