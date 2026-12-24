import SwiftUI

/// The four rounded corners of a square, its sides left open: where a code goes in the scan sheet's camera, as the
/// Camera app marks one.
struct ScanFrame: Shape {
  func path(in rect: CGRect) -> Path {
    let (left, top) = (-rect.width / 2, -rect.height / 2)
    var corner = Path()
    corner.move(to: CGPoint(x: left, y: top + ScanLayout.frameArm))
    corner.addLine(to: CGPoint(x: left, y: top + ScanLayout.frameCorner))
    corner.addQuadCurve(
      to: CGPoint(x: left + ScanLayout.frameCorner, y: top),
      control: CGPoint(x: left, y: top)
    )
    corner.addLine(to: CGPoint(x: left + ScanLayout.frameArm, y: top))
    var path = Path()
    // The top leading corner, mirrored across and down to make the four.
    for (across, down) in [(1, 1), (-1, 1), (1, -1), (-1, -1)] as [(CGFloat, CGFloat)] {
      let mirrored = CGAffineTransform(translationX: rect.midX, y: rect.midY)
        .scaledBy(x: across, y: down)
      path.addPath(corner, transform: mirrored)
    }
    return path
  }
}

#if DEBUG
  #Preview("Over the camera") {
    ScanFrame()
      .stroke(Colors.scanFrame, style: StrokeStyle(lineWidth: ScanLayout.frameLine, lineCap: .round))
      .frame(width: ScanLayout.frame, height: ScanLayout.frame)
      .frame(width: PreviewStates.phoneWidth, height: ScanLayout.camera)
      .background(.black)
  }
#endif
