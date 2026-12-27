import CoreVideo
import Metal
import QuartzCore

/// Draws decoded pictures into a `CAMetalLayer` in one pass: pixel for pixel, nearest-neighbour, when the stream is
/// the drawable's size or within a pixel or two of it, and scaled smoothly otherwise.
///
/// Made on the main thread with its window's layer, then used only on the render queue.
public struct PictureRenderer: @unchecked Sendable {
  // Unchecked: after it is made, only the render queue uses it, and a CAMetalLayer's drawables may be taken there.

  // Rounding in an aspect-locked window leaves the stream up to this many pixels short of the drawable; it is drawn
  // centred at its own size rather than stretched by a fraction of a pixel.
  private static let slack = 2

  // A picture on its way to the screen, its planes let go before the cache they came from. A texture doesn't keep its
  // cache, and CoreVideo crashes when one is let go on one thread as its cache goes on another, as when a visit ended
  // while a picture was still out: within 10,000 tries on macOS 27.0.1, and never in 120,000 with the cache kept. A
  // class, as only `deinit` says in which order its parts go.
  // Unchecked: the GPU reads these until the command buffer completes; they are only kept alive, never touched.
  // Not private, for the test of that order.
  final class InUse: @unchecked Sendable {
    let picture: CVPixelBuffer
    private var planes: (CVMetalTexture, CVMetalTexture)?
    private let textures: CVMetalTextureCache

    init(_ picture: CVPixelBuffer, planes: (CVMetalTexture, CVMetalTexture), of textures: CVMetalTextureCache) {
      self.picture = picture
      self.planes = planes
      self.textures = textures
    }

    deinit {
      planes = nil
    }
  }

  private let layer: CAMetalLayer
  private let queue: MTLCommandQueue
  private let pipeline: MTLRenderPipelineState
  private let textures: CVMetalTextureCache
  private let nearest: MTLSamplerState
  private let smooth: MTLSamplerState
  /// Told of each picture once it has reached the layer, with the frame it is, on no particular thread: for a front end
  /// that keeps the picture last drawn; nil for none.
  let drew: (@Sendable (CVPixelBuffer, PictureTag) -> Void)?

  /// Creates a renderer for a layer; fails when Metal can't draw on this device. Metal compiles the shader on threads
  /// of its own, as the first time after an install that takes 0.2 to 0.3 s: asked to wait for it, the main thread
  /// stood still for all of that, and this way for 1 to 3 ms (a bench of 6 runs each on an M5 Pro with macOS 27.0.1;
  /// not measured on a phone).
  ///
  /// - Parameters:
  ///   - layer: The layer, with its device and BGRA pixel format set.
  ///   - drew: Told of each picture once it has reached the layer, with the frame it is, on no particular thread; nil
  ///     for none.
  @MainActor
  public init?(layer: CAMetalLayer, drew: (@Sendable (CVPixelBuffer, PictureTag) -> Void)? = nil) async {
    guard let device = layer.device, let queue = device.makeCommandQueue(),
      let nearest = Self.sampler(device, .nearest), let smooth = Self.sampler(device, .linear)
    else {
      Log.picture.error("Metal isn't available")
      return nil
    }
    let pipeline: MTLRenderPipelineState
    do {
      let library = try await device.makeLibrary(source: PictureShader.source, options: nil)
      let description = MTLRenderPipelineDescriptor()
      description.vertexFunction = library.makeFunction(name: "picture_vertex")
      description.fragmentFunction = library.makeFunction(name: "picture_fragment")
      description.colorAttachments[0].pixelFormat = layer.pixelFormat
      pipeline = try await device.makeRenderPipelineState(descriptor: description)
    } catch {
      Log.picture.error("The picture pipeline couldn't be made: \(error.localizedDescription, privacy: .public)")
      return nil
    }
    var textures: CVMetalTextureCache?
    // Unsafe: the cache is written through a pointer to a local that outlives the call.
    let status = unsafe CVMetalTextureCacheCreate(nil, nil, device, nil, &textures)
    guard status == kCVReturnSuccess, let textures else {
      Log.picture.error("The picture's texture cache couldn't be made: \(status, privacy: .public)")
      return nil
    }
    self.layer = layer
    self.queue = queue
    self.pipeline = pipeline
    self.textures = textures
    self.nearest = nearest
    self.smooth = smooth
    self.drew = drew
  }

  /// Draws a picture and calls `presented` with the host time it reached the screen. Only the last step, sending it to
  /// the screen, goes through `gate`, so whatever shuts the gate never waits on a drawable the layer holds back; the
  /// gate is told the size of the drawable it was drawn into, which a layer resized meanwhile may not have now.
  ///
  /// - Parameters:
  ///   - picture: A decoded 4:4:4 picture.
  ///   - gate: Runs the step that sends the picture, drawn at a size in pixels, to the screen, or doesn't, and says
  ///     whether it did.
  ///   - landed: Told of the picture once it has reached the layer, before `presented`; nil for nothing.
  ///   - presented: Called once it is on screen, on no particular thread.
  /// - Returns: Whether it was drawn; when not, `presented` is never called.
  public func draw(
    _ picture: CVPixelBuffer,
    through gate: (_ drawable: PictureSize, _ present: () -> Void) -> Bool,
    landed: (@Sendable (CVPixelBuffer) -> Void)? = nil,
    presented: @escaping @Sendable (UInt64, Bool) -> Void
  ) -> Bool {
    guard let luma = texture(picture, plane: 0, format: .r8Unorm),
      let chroma = texture(picture, plane: 1, format: .rg8Unorm),
      let lumaTexture = CVMetalTextureGetTexture(luma),
      let chromaTexture = CVMetalTextureGetTexture(chroma),
      let drawable = layer.nextDrawable(),
      let commands = queue.makeCommandBuffer()
    else {
      return false
    }
    guard encode(lumaTexture, chromaTexture, into: drawable.texture, on: commands) else {
      return false
    }
    let inUse = InUse(picture, planes: (luma, chroma), of: textures)
    // A picture handed to the layer has landed whether or not the screen showed it: a layer kept clear until a new
    // part's picture lands is never composited, so its drawables report no time, and waiting for one would keep it
    // clear for good.
    whenShown(inUse, commands: commands, drawable: drawable) { time, drawn in
      if drawn {
        landed?(inUse.picture)
      }
      presented(time, drawn)
    }
    let size = PictureSize(width: drawable.texture.width, height: drawable.texture.height)
    let drawn = gate(size) {
      commands.present(drawable)
      commands.commit()
    }
    // The cache's housekeeping, which CoreVideo asks for periodically: textures of pools gone, as after a resize or a
    // display switch, are let go rather than kept.
    CVMetalTextureCacheFlush(textures, 0)
    return drawn
  }

  // One pass that draws the picture's two planes into the drawable's texture; false when no encoder could be made.
  private func encode(
    _ luma: MTLTexture,
    _ chroma: MTLTexture,
    into target: MTLTexture,
    on commands: MTLCommandBuffer
  ) -> Bool {
    let exact = abs(target.width - luma.width) <= Self.slack && abs(target.height - luma.height) <= Self.slack
    let area = Self.area(of: (luma.width, luma.height), in: (target.width, target.height), exact: exact)
    let pass = MTLRenderPassDescriptor()
    pass.colorAttachments[0].texture = target
    pass.colorAttachments[0].loadAction = area.fills ? .dontCare : .clear
    pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
    pass.colorAttachments[0].storeAction = .store
    guard let encoder = commands.makeRenderCommandEncoder(descriptor: pass) else {
      return false
    }
    encoder.setViewport(
      MTLViewport(originX: area.x, originY: area.y, width: area.width, height: area.height, znear: 0, zfar: 1)
    )
    encoder.setRenderPipelineState(pipeline)
    encoder.setFragmentTexture(luma, index: 0)
    encoder.setFragmentTexture(chroma, index: 1)
    encoder.setFragmentSamplerState(exact ? nearest : smooth, index: 0)
    encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
    encoder.endEncoding()
    return true
  }

  // Keeps the picture alive until the GPU is done with it, and calls `presented` once with when it reached the screen,
  // or, where the screen never says, with when it counted as landed (``PictureLanding``), and whether the GPU drew it.
  private func whenShown(
    _ inUse: InUse,
    commands: MTLCommandBuffer,
    drawable: CAMetalDrawable,
    presented: @escaping @Sendable (_ time: UInt64, _ drawn: Bool) -> Void
  ) {
    // One landing for a device and the simulator alike. The simulator's drawables can't say they reached the screen,
    // so there a picture lands a while after the GPU finished it, as on a device whose screen never says.
    let landing = PictureLanding(presented)
    #if !targetEnvironment(simulator)
      // A drawable presented at no time wasn't composited, as on a clear layer: the time is read as it is let go.
      drawable.addPresentedHandler { drawable in
        let time = drawable.presentedTime > 0 ? drawable.presentedTime : CACurrentMediaTime()
        landing.land(at: UInt64(time * 1_000_000_000))
      }
    #endif
    commands.addCompletedHandler { commands in
      withExtendedLifetime(inUse) {}
      landing.finished(drew: commands.status != .error) { UInt64(CACurrentMediaTime() * 1_000_000_000) }
    }
  }

  /// Where the picture goes in the drawable: centred at its own size when it is the drawable's within a pixel or two,
  /// else as large as fits in its own shape, with black bars where the shapes differ, as in full screen.
  ///
  /// - Parameters:
  ///   - picture: The picture's size in pixels.
  ///   - drawable: The drawable's size in pixels.
  ///   - exact: Whether the picture is drawn pixel for pixel.
  /// - Returns: The area, and whether it covers the whole drawable.
  static func area(
    of picture: (Int, Int),
    in drawable: (Int, Int),
    exact: Bool
  ) -> (x: Double, y: Double, width: Double, height: Double, fills: Bool) {
    let target = (Double(drawable.0), Double(drawable.1))
    let source = (Double(picture.0), Double(picture.1))
    guard source.0 > 0, source.1 > 0 else {
      return (0, 0, target.0, target.1, true)
    }
    let scale = exact ? 1 : min(target.0 / source.0, target.1 / source.1)
    let fitted = (source.0 * scale, source.1 * scale)
    let width = fitted.0.rounded()
    let height = fitted.1.rounded()
    let margin = ((target.0 - width) / 2, (target.1 - height) / 2)
    return (margin.0.rounded(.down), margin.1.rounded(.down), width, height, width >= target.0 && height >= target.1)
  }

  private func texture(_ picture: CVPixelBuffer, plane: Int, format: MTLPixelFormat) -> CVMetalTexture? {
    var texture: CVMetalTexture?
    // Unsafe: the texture is written through a pointer to a local that outlives the call.
    let status = unsafe CVMetalTextureCacheCreateTextureFromImage(
      nil,
      textures,
      picture,
      nil,
      format,
      CVPixelBufferGetWidthOfPlane(picture, plane),
      CVPixelBufferGetHeightOfPlane(picture, plane),
      plane,
      &texture
    )
    return status == kCVReturnSuccess ? texture : nil
  }

  private static func sampler(_ device: MTLDevice, _ filter: MTLSamplerMinMagFilter) -> MTLSamplerState? {
    let description = MTLSamplerDescriptor()
    description.minFilter = filter
    description.magFilter = filter
    return device.makeSamplerState(descriptor: description)
  }
}
