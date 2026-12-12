#if DEBUG && os(iOS)
  import CoreGraphics
  import EchoWire
  import Foundation
  import QuartzCore

  /// A debug build's stand-in for the Mac's stream on a sample's live stage: each viewport the stage tells is answered
  /// a moment later, as over a network, with a new generation of the part asked for, whose first picture lands a
  /// moment after that, coarse as a key frame is, and sharpens a moment later. Its pictures are a grid drawn afresh at
  /// each generation's own pixels, so what a zoom shows can be read, and are kept as a stream's are, so the stills
  /// the stage stands meanwhile can be looked at on a simulator.
  @MainActor
  final class SampleStream {
    private weak var pane: StagePane?
    private let draw: (CGSize, CGRect, CGRect?) -> CGImage?
    private let clock: any Clock<Duration>
    private var generation: UInt32 = 0
    private var serving: Task<Void, Never>?
    // The last generation's size and part, once its pictures have sharpened.
    private var sharp: (size: CGSize, part: CGRect, generation: UInt32)?

    /// A mark drawn on the pictures, as the Mac's caret, as shares of the display; nil for none. Each change draws the
    /// picture again.
    var mark: CGRect? {
      didSet {
        if let sharp {
          show(draw(sharp.size, sharp.part, mark), of: sharp.generation)
        }
      }
    }

    // How long the Mac takes to answer a viewport, its first picture to land after that, and each next to sharpen it.
    private static let answer = Duration.milliseconds(250)
    private static let firstPicture = Duration.milliseconds(150)
    private static let sharpen = Duration.milliseconds(120)
    // How many times fewer pixels across and down each picture of a generation has than its last: a coarse key frame,
    // then pictures that sharpen it.
    private static let coarseness: [CGFloat] = [2, 1.5, 1]

    /// Creates the stream for a sample's pane.
    ///
    /// - Parameters:
    ///   - pane: The pane, whose layer shows the pictures.
    ///   - clock: What its moments are timed on: the real clock on a device, a test's own in a test.
    ///   - draw: Draws the picture of a part of the display, as shares of it, at a size in pixels, with a mark on it.
    init(pane: StagePane, clock: any Clock<Duration>, draw: @escaping (CGSize, CGRect, CGRect?) -> CGImage?) {
      self.pane = pane
      self.clock = clock
      self.draw = draw
    }

    /// The stage told a viewport: a new generation of it starts a moment later, in place of any not yet started.
    ///
    /// - Parameter viewport: The viewport.
    func asked(_ viewport: Viewport) {
      serving?.cancel()
      let clock = clock
      // Unstructured: the answer comes later, as over a network; a newer viewport cancels it.
      serving = Task { [weak self] in
        guard (try? await clock.sleep(for: Self.answer)) != nil, !Task.isCancelled else {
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
      await pane.started(started)
      sharp = nil
      var wait = Self.firstPicture
      for coarse in Self.coarseness {
        guard (try? await clock.sleep(for: wait)) != nil, !Task.isCancelled else {
          return
        }
        show(draw(CGSize(width: size.width / coarse, height: size.height / coarse), part, mark), of: generation)
        wait = Self.sharpen
      }
      sharp = (size, part, generation)
    }

    // A picture of `generation` lands in the layer, and is kept as a stream's is.
    private func show(_ image: CGImage?, of generation: UInt32) {
      guard let pane, let image else {
        return
      }
      // At once, as a stream's picture lands, never with a layer's implicit fade from the picture before.
      CATransaction.begin()
      CATransaction.setDisableActions(true)
      pane.metalLayer.contents = image
      CATransaction.commit()
      pane.drawn.drew(image, of: generation)
    }
  }
#endif
