import SwiftUI

/// The arrows on their key of the keys row: a ring with four solid arrowheads round a dot inside, its line as thick as
/// the lines of the symbols beside it (``JoystickLook/key``), in the ink it is given.
struct ArrowsGlyph: View {
  var body: some View {
    GeometryReader { room in
      let side = min(room.size.width, room.size.height)
      ZStack {
        Circle()
          .inset(by: JoystickLook.ringInset * side)
          .strokeBorder(lineWidth: JoystickLook.ringLine * side)
          .frame(width: side, height: side)
        ForEach(JoystickLook.ways, id: \.arrow) { way in
          ArrowJoystickHead(toward: way.toward, look: .key)
            .stroke(style: JoystickLook.key.line(side: side))
        }
        Circle()
          .stroke(lineWidth: JoystickLook.key.dot * (1 - JoystickLook.dotCore) * side)
          .frame(width: JoystickLook.key.dot * JoystickLook.dotCore * side)
      }
      .frame(width: room.size.width, height: room.size.height)
    }
  }
}

#if DEBUG
  #Preview("Beside the row's other symbols, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.l) {
        ForEach([KeyRowKey.command, .arrows, .keyboard], id: \.self) { key in
          KeyRowGlyph(face: PreviewStates.keyRowCap(key).face)
        }
      }
      .padding(Spacing.l)
    }
  }
#endif
