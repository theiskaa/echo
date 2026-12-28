import SwiftUI

/// Omarchy's mark, drawn in the foreground's colour as the system draws its symbols of Macs: two frames, one in the
/// other, with round corners. It fills its frame, its lines on whole pixels, so it is sharp at a row's size.
struct OmarchyMark: View {
  /// Its line, in the mark's cells.
  var line = OmarchyLayout.line

  var body: some View {
    Canvas { context, size in
      Self.draw(in: context, size: size, line: line)
    }
    .aspectRatio(OmarchyLayout.cells, contentMode: .fit)
  }

  // Draws the mark in the middle of `size`, as large as fits.
  private nonisolated static func draw(in context: GraphicsContext, size: CGSize, line: CGFloat) {
    let cells = OmarchyLayout.cells
    let cell = min(size.width / cells.width, size.height / cells.height)
    let pixels = context.environment.displayScale
    func whole(_ length: CGFloat) -> CGFloat {
      let count = length * pixels
      return count.rounded() / pixels
    }
    let width = max(whole(line * cell), 1 / pixels)
    let half = width / 2
    let mark = CGSize(width: whole(cells.width * cell), height: whole(cells.height * cell))
    let outer = CGRect(origin: .zero, size: mark)
      .insetBy(dx: half, dy: half)
    let step = whole(OmarchyLayout.step * cell)
    let inner = outer.insetBy(dx: step, dy: step)
    let joint = CGPoint(
      x: whole(OmarchyLayout.joint.x * cell - half) + half,
      y: whole(OmarchyLayout.joint.y * cell - half) + half
    )
    let corner = OmarchyLayout.corner * cell
    let innerCorner = OmarchyLayout.innerCorner * cell

    var lines = Path()
    lines.move(to: CGPoint(x: joint.x, y: inner.maxY))
    lines.addLine(to: CGPoint(x: joint.x, y: outer.maxY))
    lines.frame(outer, corner: corner)
    lines.addLine(to: CGPoint(x: whole(OmarchyLayout.footAfterGap * cell), y: outer.maxY))
    lines.move(to: CGPoint(x: joint.x, y: outer.minY))
    lines.addLine(to: CGPoint(x: joint.x, y: inner.minY))
    lines.frame(inner, corner: innerCorner, fromTop: true)
    lines.addLine(to: CGPoint(x: whole(OmarchyLayout.topAfterGap * cell), y: inner.minY))
    lines.move(to: CGPoint(x: outer.minX, y: joint.y))
    lines.addLine(to: CGPoint(x: inner.minX, y: joint.y))

    var context = context
    context.translateBy(x: whole((size.width - mark.width) / 2), y: whole((size.height - mark.height) / 2))
    context.stroke(lines, with: .foreground, lineWidth: width)
  }
}

extension Path {
  // Goes on round a frame's four corners: from its foot clockwise, or from its top the other way round.
  fileprivate nonisolated mutating func frame(_ rect: CGRect, corner: CGFloat, fromTop: Bool = false) {
    let left = [CGPoint(x: rect.minX, y: rect.maxY), CGPoint(x: rect.minX, y: rect.minY)]
    let right = [CGPoint(x: rect.maxX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.maxY)]
    let corners = fromTop ? left.reversed() + right.reversed() : left + right
    let end = CGPoint(x: rect.midX, y: fromTop ? rect.minY : rect.maxY)
    for (at, next) in zip(corners, corners.dropFirst() + [end]) {
      addArc(tangent1End: at, tangent2End: next, radius: corner)
    }
  }
}

#if DEBUG
  #Preview("At a row's size and a page's, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.l) {
        OmarchyMark()
          .frame(height: ControlLayout.tile)
        OmarchyMark(line: OmarchyLayout.thinLine)
          .frame(height: EditorLayout.figure)
      }
      .padding(Spacing.l)
    }
  }
#endif
