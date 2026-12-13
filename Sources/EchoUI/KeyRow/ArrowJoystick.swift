import SwiftUI

/// The four arrows as one joystick, as the keys row draws the arrows' key and its dial: a round glass well, a solid
/// arrowhead toward each edge and a white dot at the middle, drawn from shapes at the size it is given, by its look
/// (``JoystickLook``). The arrow going lights its arrowhead in the accent with an arc on its side. While a finger holds
/// it the dot is its knob, following the finger on a quick spring and stopping at the rim; with no finger it leans
/// toward the arrow going; it springs back to the middle as the finger lifts, and stays there under Reduce Motion.
/// While a finger holds the key, the well takes the accent's tint, with no edge, so it never reads as a modifier held
/// once. Increase Contrast draws every arrowhead at full strength and the well's edge clear.
struct ArrowJoystick: View {
  /// The arrow going; nil while none is.
  let lit: KeyRowKey?
  /// How it is drawn: on the key, or on the dial.
  var look = JoystickLook.key
  /// Whether a finger holds the key.
  var held = false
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
    .animation(Motion.strong(held ? Motion.lightIn : Motion.lightOut), value: held)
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

  // The well's edge, clear under Increase Contrast.
  private var rim: Color {
    contrast == .increased ? Palette.joystickRimContrast : Palette.joystickRim
  }

  private func drawn(side: CGFloat) -> some View {
    ZStack {
      well(side: side)
        .opacity(drawnLook.well ? 1 : 0)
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

  // The glass well: lightest a little above its middle with a hairline edge, or the accent's tint alone while held.
  private func well(side: CGFloat) -> some View {
    ZStack {
      Circle()
        .fill(
          RadialGradient(
            colors: [Palette.joystickWellLight, Palette.joystickWellEdge],
            center: JoystickLook.wellLight,
            startRadius: .zero,
            endRadius: side / 2
          )
        )
        .strokeBorder(rim, lineWidth: JoystickLook.rim)
        .opacity(held ? 0 : 1)
      Circle()
        .fill(Palette.accentHeld)
        .opacity(held ? 1 : 0)
    }
  }
}

#if DEBUG
  #Preview("At rest, each arrow going, and held, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        HStack(spacing: Spacing.l) {
          ArrowJoystick(lit: nil)
          ForEach(PreviewStates.keyRowCap(.arrows).parts, id: \.key) { arrow in
            ArrowJoystick(lit: arrow.key)
          }
          ArrowJoystick(lit: .right, held: true, knob: CGSize(width: 1, height: 0))
        }
        .frame(height: KeyRowLayout.highlight)
        ArrowJoystick(lit: .right, look: .dial)
          .frame(width: KeyRowFit.key(KeyRowLayout.key) * KeyRowLayout.dialScale)
      }
      .padding(Spacing.l)
      .background(PreviewStates.wallpaper)
    }
  }
#endif
