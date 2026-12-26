import SwiftUI

/// The four arrows as one joystick, as the arrows' dial shows it (``ArrowDial``): a solid arrowhead toward each edge
/// and a white knob at the middle, drawn from shapes at the size it is given (``JoystickLook/dial``). The arrow going
/// lights its side in the accent, strongest at the edge, its arrowhead white on it. It lights quickly, from half its
/// light, and goes out softly, so turning from one arrow to the next is one move, and blinks with each repeat, so a
/// held arrow is seen going again and again; under Reduce Motion it stays lit. While a finger holds the key the knob
/// follows it on a quick spring and stops at the rim; it springs back to the middle as the finger lifts, and stays
/// there under Reduce Motion.
/// Increase Contrast draws every arrowhead at full strength.
struct ArrowJoystick: View {
  /// The arrow going; nil while none is.
  let lit: KeyRowKey?
  /// How many arrows have gone, each repeat counted.
  let count: Int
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
  }

  private let look = JoystickLook.dial

  private func drawn(side: CGFloat) -> some View {
    ZStack {
      ArrowJoystickSides(lit: lit, count: count, side: side)
      ForEach(JoystickLook.ways, id: \.arrow) { way in
        ArrowJoystickHead(toward: way.toward, look: look)
          .stroke(ink(way.arrow), style: look.line(side: side))
      }
      Circle()
        .fill(Colors.joystickDot)
        .strokeBorder(Colors.shadow.opacity(JoystickLook.knobEdgeInk), lineWidth: JoystickLook.knobEdge)
        .shadow(
          color: Colors.shadow.opacity(JoystickLook.knobShadowInk),
          radius: JoystickLook.knobShadow,
          y: JoystickLook.knobShadowDrop
        )
        .frame(width: look.dot * side, height: look.dot * side)
        .offset(dot(side: side))
        .animation(knob == nil ? Motion.knobReturn : Motion.knobFollow, value: knob)
    }
  }

  private func ink(_ arrow: KeyRowKey) -> Color {
    guard arrow != lit else {
      return Colors.onAccent
    }
    return Color.primary.opacity(contrast == .increased ? JoystickLook.contrastHeadInk : JoystickLook.headInk)
  }

  // Where the knob stands: following the finger while one holds it, else leaning toward the arrow going.
  private func dot(side: CGFloat) -> CGSize {
    guard let knob else {
      return look.leaning(
        toward: JoystickLook.ways.first { $0.arrow == lit }?.toward,
        side: side,
        moves: !reduceMotion
      )
    }
    return look.following(knob, side: side, moves: !reduceMotion)
  }
}

#if DEBUG
  #Preview("At rest, each arrow going, and held, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.l) {
        ArrowJoystick(lit: nil, count: 0)
        ForEach(PreviewStates.keyRowCap(.arrows).parts, id: \.key) { arrow in
          ArrowJoystick(lit: arrow.key, count: 1)
        }
        ArrowJoystick(lit: .right, count: 1, knob: CGSize(width: 1, height: 0))
      }
      .frame(height: KeyRowFit.key(KeyRowLayout.key) * KeyRowLayout.dialScale)
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
