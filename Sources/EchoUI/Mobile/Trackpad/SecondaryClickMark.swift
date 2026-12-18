import SwiftUI

/// The Mac's own picture of a secondary click, as the pad's corner shows it until first used: a mouse drawn as a line,
/// its right button filled. It takes the pad's place ink, and the size it is given.
struct SecondaryClickMark: View {
  var body: some View {
    Canvas { context, size in
      let line = TouchLayout.padLine
      let body = CGRect(origin: .zero, size: size)
        .insetBy(dx: line / 2, dy: line / 2)
      let radius = body.width / 2
      let shell = Path(roundedRect: body, cornerRadius: radius, style: .continuous)
      let buttons = body.minY + radius + line
      var button = Path()
      button.move(to: CGPoint(x: body.midX, y: body.minY))
      button.addArc(
        center: CGPoint(x: body.midX, y: body.minY + radius),
        radius: radius,
        startAngle: .radians(-.pi / 2),
        endAngle: .zero,
        clockwise: false
      )
      button.addLine(to: CGPoint(x: body.maxX, y: buttons))
      button.addLine(to: CGPoint(x: body.midX, y: buttons))
      button.closeSubpath()
      var parting = Path()
      parting.move(to: CGPoint(x: body.midX, y: body.minY))
      parting.addLine(to: CGPoint(x: body.midX, y: buttons))
      let ink = GraphicsContext.Shading.color(Palette.padPlaceInk)
      context.stroke(shell, with: ink, lineWidth: line)
      context.fill(button, with: ink)
      context.stroke(parting, with: ink, lineWidth: line)
    }
    .accessibilityHidden(true)
  }
}

#if DEBUG
  #Preview("At the pad's corner and larger, light and dark") {
    let mark = TouchLayout.padCornerMark
    LightAndDark {
      HStack(spacing: Spacing.l) {
        SecondaryClickMark()
          .frame(width: mark.width, height: mark.height)
        SecondaryClickMark()
          .frame(width: mark.width * 4, height: mark.height * 4)
      }
      .padding()
      .background(Palette.page)
    }
  }
#endif
