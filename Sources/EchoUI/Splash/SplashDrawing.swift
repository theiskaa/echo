import SwiftUI

/// The splash at one moment (``SplashFrame``): the dark ground with the hole in it that the page shows through, the
/// ring with the disc's gap cut out of it, then the disc, in its landing's colour where it is inside the hole.
struct SplashDrawing: View {
  /// Seconds since the splash began.
  let time: Double
  /// Where its disc comes to rest, in the drawing's own space; nil when it goes nowhere.
  var landing: SplashLanding?
  /// Whether the disc rides there on the ring's edge.
  var rides = false
  /// When that place went from the page, if it has.
  var gone: Double?

  var body: some View {
    Canvas { context, room in
      let frame = frame(in: room)
      Self.drawGround(frame, in: room, context)
      Self.drawRing(frame, context)
      drawDisc(frame, context)
    }
    // Once the hole is larger than the room, the ground's fill reaches past it.
    .clipped()
  }

  private func frame(in room: CGSize) -> SplashFrame {
    let unit = SplashLayout.unit(in: room)
    let place = landing.map { SplashFrame.Circle(filling: $0.disc) }
    guard let gone else {
      return SplashFrame(at: time, in: room, unit: unit, landing: place, rides: rides)
    }
    return SplashFrame(at: time, in: room, unit: unit, landing: place, rides: rides, gone: gone)
  }

  private static func drawGround(_ frame: SplashFrame, in room: CGSize, _ context: GraphicsContext) {
    let whole = CGRect(origin: .zero, size: room)
    var ground = Path(whole)
    if let hole = frame.hole {
      ground.addEllipse(in: hole.frame)
    }
    let gradient = GraphicsContext.Shading.radialGradient(
      Gradient(colors: [Colors.splashMiddle, Colors.splashEdge]),
      center: CGPoint(x: whole.midX, y: whole.midY),
      startRadius: .zero,
      endRadius: hypot(room.width, room.height) / 2 * SplashLayout.groundReach
    )
    context.fill(ground, with: gradient, style: FillStyle(eoFill: true))
  }

  private static func drawRing(_ frame: SplashFrame, _ context: GraphicsContext) {
    guard let ring = frame.ring else {
      return
    }
    var path = Path(ellipseIn: ring.frame)
    let inner = ring.radius - frame.ringWidth
    if inner > SplashLayout.leastHole {
      path.addEllipse(in: SplashFrame.Circle(center: ring.center, radius: inner).frame)
    }
    var faded = context
    faded.opacity = frame.ringOpacity
    faded.drawLayer { layer in
      layer.fill(path, with: .color(Colors.splashMark), style: FillStyle(eoFill: true))
      layer.blendMode = .clear
      layer.fill(
        Path(ellipseIn: SplashFrame.Circle(center: frame.disc.center, radius: frame.gap).frame),
        with: .foreground
      )
    }
  }

  private func drawDisc(_ frame: SplashFrame, _ context: GraphicsContext) {
    let disc = Path(ellipseIn: frame.disc.frame)
    var inside = context
    inside.opacity = frame.discOpacity
    inside.fill(disc, with: .color(Colors.splashMark))
    guard let landing, let hole = frame.hole else {
      return
    }
    inside.clip(to: Path(ellipseIn: hole.frame))
    inside.fill(disc, with: .color(landing.color(ink: frame.landedInk)))
  }
}

#if DEBUG
  #Preview("Still, to a first page's mark on a Mac") {
    PreviewStates.splashStills(in: PreviewStates.mainSize, landing: PreviewStates.splashMacMark)
  }

  #Preview("Still, riding to a live Mac's dot") {
    PreviewStates.splashStills(in: PreviewStates.mainSize, landing: PreviewStates.splashDot, rides: true)
  }

  #Preview("Still, on iPhone") {
    PreviewStates.splashStills(in: PreviewStates.splashPhone, landing: PreviewStates.splashPhoneMark)
  }
#endif
