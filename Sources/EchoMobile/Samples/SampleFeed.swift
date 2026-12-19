#if DEBUG && os(iOS)
  import Metal
  import QuartzCore

  /// A debug build's stand-in for the Mac's stream on a sample's live stage, launched with `-frames YES`: each refresh
  /// a new picture lands in the stage's layer, at the layer's drawable size as a stream's do, its colour stepping round
  /// a wheel, so a zoom or a pan can be watched and measured while pictures keep landing. It draws on the main thread,
  /// where a stream's pictures never are, so what it costs there counts against what is measured. It draws for the
  /// rest of the launch.
  final class SampleFeed {
    private let layer: CAMetalLayer
    private let queue: MTLCommandQueue
    private var link: CADisplayLink?
    private var count = 0

    // How many pictures the colour takes to go round its wheel once.
    private static let round = 120

    /// Creates the feed over a stage's layer, or nil when Metal can't draw.
    ///
    /// - Parameter layer: The layer, set up as a picture's.
    init?(layer: CAMetalLayer) {
      guard let queue = layer.device?.makeCommandQueue() else {
        return nil
      }
      self.layer = layer
      self.queue = queue
    }

    /// Starts drawing.
    func start() {
      let link = CADisplayLink(target: self, selector: #selector(refreshed))
      link.add(to: .main, forMode: .common)
      self.link = link
    }

    @objc private func refreshed(_ link: CADisplayLink) {
      count += 1
      guard layer.drawableSize.width >= 1, let drawable = layer.nextDrawable(),
        let commands = queue.makeCommandBuffer()
      else {
        return
      }
      let turn = Double(count % Self.round) / Double(Self.round) * 2 * .pi
      let pass = MTLRenderPassDescriptor()
      pass.colorAttachments[0].texture = drawable.texture
      pass.colorAttachments[0].loadAction = .clear
      pass.colorAttachments[0].storeAction = .store
      pass.colorAttachments[0].clearColor = MTLClearColor(
        red: (1 + sin(turn)) / 2,
        green: (1 + sin(turn + 2 * .pi / 3)) / 2,
        blue: (1 + sin(turn + 4 * .pi / 3)) / 2,
        alpha: 1
      )
      commands.makeRenderCommandEncoder(descriptor: pass)?
        .endEncoding()
      commands.present(drawable)
      commands.commit()
    }
  }
#endif
