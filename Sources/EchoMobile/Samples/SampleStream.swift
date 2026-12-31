#if DEBUG && os(iOS)
  import CoreGraphics
  import EchoFront
  import EchoViewer
  import EchoWire
  import Foundation
  import QuartzCore

  /// A debug build's stand-in for the Mac's stream on a sample's live stage: each viewport the stage tells is answered
  /// a moment later, as over a network, with a new generation of the part asked for, whose first picture lands a
  /// moment after that, coarse as a key frame is, and sharpens a moment later. Its pictures are a grid drawn afresh at
  /// each generation's own pixels, so what a zoom shows can be read, and are kept as a stream's are, so the stills
  /// the stage stands meanwhile can be looked at on a simulator. They reach the layer through a gate by generation, as
  /// a session's do. Where the stage switches displays, a picture of the generation before still lands a moment after
  /// each ask, as one already on its way over a network would. Its pictures are drawn straight into the layer, never
  /// decoded, rendered or presented as a session's are: a sample proves where pictures stand and when, never that a
  /// device's decoder, renderer or display shows them.
  @MainActor
  final class SampleStream {
    /// Draws the picture of a part of a display, as shares of it, at a size in pixels, with a mark on it.
    typealias Draw = @concurrent @Sendable (CGSize, CGRect, CGRect?, UInt32) async -> CGImage?

    private weak var pane: StagePane?
    private let draw: Draw
    private let clock: any Clock<Duration>
    private let gate: PictureGate
    // How many times longer each moment takes than its own.
    private let slowness: Int
    // Whether a picture of the generation before lands a moment after each ask.
    private let late: Bool
    private var generation: UInt32 = 0
    // Numbers each picture shown, as a stream numbers its frames.
    private var frames: UInt32 = 0
    private var serving: Task<Void, Never>?
    private var landing: Task<Void, Never>?
    private var marking: Task<Void, Never>?
    // The last generation's size, part and display, once its pictures have sharpened.
    private var sharp: (size: CGSize, part: CGRect, display: UInt32, generation: UInt32)?

    /// A mark drawn on the pictures, as the Mac's caret, as shares of the display; nil for none. Each change draws the
    /// picture again.
    var mark: CGRect? {
      didSet {
        guard let sharp else {
          return
        }
        marking?.cancel()
        // Unstructured: the picture with the mark lands once drawn; a newer mark cancels it.
        marking = Task { [draw, mark, weak self] in
          let image = await draw(sharp.size, sharp.part, mark, sharp.display)
          if !Task.isCancelled {
            self?.show(image, of: sharp.generation, qp: Self.finest)
          }
        }
      }
    }

    // How long the Mac takes to answer a viewport, its first picture to land after that, and each next to sharpen it.
    private static let answer = Duration.milliseconds(250)
    private static let firstPicture = Duration.milliseconds(150)
    private static let sharpen = Duration.milliseconds(120)
    // How long after an ask a picture of the generation before lands, where one does.
    private static let lateBy = Duration.milliseconds(120)
    // How many times fewer pixels across and down each picture of a generation has than its last, and how finely it
    // stands for being encoded: a coarse key frame, then pictures that sharpen it.
    private static let steps: [(coarse: CGFloat, qp: UInt8)] = [(2, 44), (1.5, 32), (1, finest)]
    // How finely a sharp picture stands for being encoded.
    private static let finest: UInt8 = 22

    /// Creates the stream for a sample's pane.
    ///
    /// - Parameters:
    ///   - pane: The pane, whose layer shows the pictures.
    ///   - clock: What its moments are timed on: the real clock on a device, a test's own in a test.
    ///   - gate: What its pictures reach the layer through.
    ///   - slowness: How many times longer each moment takes; 1 for its own.
    ///   - late: Whether a picture of the generation before lands a moment after each ask.
    ///   - draw: Draws the picture of a part of a display, as shares of it, at a size in pixels, with a mark on it.
    init(
      pane: StagePane,
      clock: any Clock<Duration>,
      gate: PictureGate,
      slowness: Int = 1,
      late: Bool = false,
      draw: @escaping Draw
    ) {
      self.pane = pane
      self.clock = clock
      self.gate = gate
      self.slowness = max(1, slowness)
      self.late = late
      self.draw = draw
    }

    /// The stage told a viewport: a new generation of it starts a moment later, in place of any not yet started.
    ///
    /// - Parameter viewport: The viewport.
    func asked(_ viewport: Viewport) {
      serving?.cancel()
      let clock = clock
      let slowness = slowness
      if late, let sharp {
        landing?.cancel()
        // Unstructured: a picture already on its way lands a moment later, whatever was asked meanwhile.
        landing = Task { [weak self] in
          guard (try? await clock.sleep(for: Self.lateBy * slowness)) != nil, !Task.isCancelled, let self else {
            return
          }
          let image = await draw(sharp.size, sharp.part, mark, sharp.display)
          show(image, of: sharp.generation, qp: Self.finest)
        }
      }
      // Unstructured: the answer comes later, as over a network; a newer viewport cancels it.
      serving = Task { [weak self] in
        guard (try? await clock.sleep(for: Self.answer * slowness)) != nil, !Task.isCancelled else {
          return
        }
        await self?.serve(viewport)
      }
    }

    private func serve(_ viewport: Viewport) async {
      guard let pane else {
        return
      }
      generation += 1
      let generation = generation
      let part =
        viewport.region.map {
          CGRect(
            x: Pointer.share($0.x),
            y: Pointer.share($0.y),
            width: Pointer.share($0.width),
            height: Pointer.share($0.height)
          )
        } ?? CGRect(x: 0, y: 0, width: 1, height: 1)
      let size = CGSize(width: Int(viewport.width), height: Int(viewport.height))
      let started = StreamStarted(
        generation: generation,
        display: viewport.display,
        width: UInt32(size.width),
        height: UInt32(size.height),
        region: viewport.region
      )
      guard await pane.started(started) else {
        return
      }
      gate.letThrough(generation)
      sharp = nil
      var wait = Self.firstPicture * slowness
      for (index, step) in Self.steps.enumerated() {
        guard (try? await clock.sleep(for: wait)) != nil, !Task.isCancelled else {
          return
        }
        let scaled = CGSize(width: size.width / step.coarse, height: size.height / step.coarse)
        let image = await draw(scaled, part, mark, viewport.display)
        guard !Task.isCancelled else {
          return
        }
        show(image, of: generation, qp: step.qp, key: index == 0, sharpening: index > 0)
        wait = Self.sharpen * slowness
      }
      sharp = (size, part, viewport.display, generation)
    }

    // A picture of `generation` lands in the layer, and is kept as a stream's is: a key frame, one that sharpens, or a
    // change of what shows, encoded as finely as `qp` says.
    private func show(
      _ image: CGImage?,
      of generation: UInt32,
      qp: UInt8,
      key: Bool = false,
      sharpening: Bool = false
    ) {
      guard let pane, let image else {
        return
      }
      frames += 1
      let tag = PictureTag(generation: generation, frame: frames, qp: qp, isKey: key, isSharpening: sharpening)
      // At once, as a stream's picture lands, never with a layer's implicit fade from the picture before.
      let went = gate.passes(generation) {
        CALayer.atOnce {
          pane.metalLayer.contents = image
        }
      }
      if went {
        pane.drawn.drew(image, tag)
      }
    }
  }
#endif
