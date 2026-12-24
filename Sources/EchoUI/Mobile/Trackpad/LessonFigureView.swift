import SwiftUI

/// A gesture of the trackpad's lesson, played on a loop as fingers on the pad (``LessonFigure``): each finger a soft
/// fingertip in the accent with a soft edge, pressing and ringing out as it taps, a ring filling round it as it holds,
/// stronger while it drags, leaving a short soft trail as it moves, as a real finger does on the pad. With Reduce
/// Motion it is a still picture of the gesture at the moment that says it best, its trail showing which way it goes,
/// and it comes to stand so once it has played a while: a person may only watch the Mac, and never do the step. On a
/// small pad of its own where it stands in the card over the picture, smaller. Its fingers shrink with it where it is
/// drawn smaller than its full size.
struct LessonFigureView: View {
  let gesture: PadGesture
  /// Whether it stands on a small pad of its own, in the card, rather than on the trackpad itself.
  var framed = false
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var start = Date.now
  // Whether it stands still now, so nothing is drawn again.
  @State private var hasPlayed = false

  var body: some View {
    TimelineView(.animation(paused: reduceMotion || hasPlayed)) { timeline in
      Canvas { context, size in
        draw(in: &context, size: size, at: phase(timeline.date))
      }
      .onChange(of: LessonFigure.hasPlayed(gesture, after: timeline.date.timeIntervalSince(start))) { _, played in
        hasPlayed = played
      }
    }
    .onAppear {
      start = .now
      hasPlayed = false
    }
    .background {
      if framed {
        RoundedRectangle(cornerRadius: TrackpadLessonLayout.cardPadCorner, style: .continuous)
          .fill(Colors.padSlab)
          .overlay {
            RoundedRectangle(cornerRadius: TrackpadLessonLayout.cardPadCorner, style: .continuous)
              .strokeBorder(Colors.padEdge, lineWidth: ControlLayout.hairline)
          }
      }
    }
    .accessibilityHidden(true)
  }

  // Where in the loop the picture is: held still with Reduce Motion.
  private func phase(_ date: Date) -> Double {
    reduceMotion ? LessonFigure.still(gesture) : LessonFigure.phase(gesture, after: date.timeIntervalSince(start))
  }

  // The trails, then each finger: its ring of a tap, its face, its edge and its hold's ring.
  private func draw(in context: inout GraphicsContext, size: CGSize, at phase: Double) {
    let ink = GraphicsContext.Shading.color(.accentColor)
    let scale = framed ? TrackpadLessonLayout.cardFinger : min(1, size.height / TrackpadLessonLayout.figure.height)
    let finger = LessonFigure.finger * scale
    let fingers = LessonFigure.fingers(gesture, at: phase, in: size)
    var trails = Path()
    for (tail, head) in LessonFigure.trails(gesture, of: fingers, in: size) {
      trails.move(to: tail)
      trails.addLine(to: head)
    }
    context.opacity = LessonFigure.trail * (fingers.first?.shown ?? 1)
    context.stroke(trails, with: ink, style: StrokeStyle(lineWidth: TouchLayout.trail * scale, lineCap: .round))
    for one in fingers {
      context.opacity = one.shown
      if let ripple = one.ripple {
        var ring = context
        ring.opacity = one.shown * (1 - ripple)
        let across = finger * (1 + (LessonFigure.ripple - 1) * ripple)
        ring.stroke(Path(ellipseIn: square(at: one.at, across: across)), with: ink, lineWidth: LessonFigure.line)
      }
      let across = finger * (1 - (1 - LessonFigure.pressed) * one.press)
      let disc = Path(ellipseIn: square(at: one.at, across: across))
      var face = context
      face.opacity = one.shown * LessonFigure.strength(of: one)
      face.fill(disc, with: ink)
      var edge = context
      edge.opacity = one.shown * LessonFigure.edge
      edge.stroke(disc, with: ink, lineWidth: LessonFigure.line)
      if let hold = one.hold {
        let ring = LessonFigure.holdRing(round: one.at, across: across, done: hold)
        context.stroke(ring, with: ink, style: StrokeStyle(lineWidth: LessonFigure.line * 2, lineCap: .round))
      }
    }
  }

  // A square of a size round a point.
  private func square(at middle: CGPoint, across: CGFloat) -> CGRect {
    CGRect(x: middle.x - across / 2, y: middle.y - across / 2, width: across, height: across)
  }
}

#if DEBUG
  #Preview("Each gesture, on the pad and framed") {
    VStack(spacing: Spacing.l) {
      ForEach(PadGesture.allCases, id: \.self) { gesture in
        HStack(spacing: Spacing.l) {
          LessonFigureView(gesture: gesture)
            .frame(width: TrackpadLessonLayout.figure.width, height: TrackpadLessonLayout.figure.height)
            .background(Colors.padSlab)
          LessonFigureView(gesture: gesture, framed: true)
            .frame(width: TrackpadLessonLayout.cardFigure.width, height: TrackpadLessonLayout.cardFigure.height)
        }
      }
    }
    .padding()
  }
#endif
