import CoreVideo
import EchoTestSupport
import Metal
import QuartzCore
import Testing

@testable import EchoViewer

struct PictureRendererTests {
  @Test("a picture of the drawable's size is drawn pixel for pixel, centred")
  func exact() {
    let area = PictureRenderer.area(of: (3022, 1962), in: (3024, 1964), exact: true)
    #expect(area.x == 1)
    #expect(area.width == 3022)
    #expect(!area.fills)
  }

  @Test("a picture of another shape is fitted with bars, never stretched, as in full screen")
  func letterbox() {
    let area = PictureRenderer.area(of: (3024, 1964), in: (3456, 2234), exact: false)
    #expect(abs(area.width / area.height - 3024.0 / 1964.0) < 0.002)
    #expect(area.height <= 2234)
    #expect(area.width <= 3456)
    #expect(area.x >= 0)
  }

  @Test("a picture of the same shape fills the drawable")
  func fills() {
    #expect(PictureRenderer.area(of: (1512, 982), in: (3024, 1964), exact: false).fills)
  }

  @Test(
    "a picture that reaches the layer once its sink no longer keeps pictures is never kept, and one that reaches it before is",
    .enabled(if: MTLCreateSystemDefaultDevice() != nil)
  )
  func keptOnlyWhileItLands() async throws {
    let kept = Recorder<Bool>()
    let keeps = Recorder<Bool>()
    let layer = CAMetalLayer()
    layer.device = MTLCreateSystemDefaultDevice()
    layer.pixelFormat = .bgra8Unorm
    layer.drawableSize = CGSize(width: 64, height: 40)
    let renderer = try #require(PictureRenderer(layer: layer) { _, tag in kept.record(tag.generation == 2) })
    let picture = try #require(Self.picture())
    // Each picture is drawn while pictures are kept. As the first is sent they no longer are, so it lands only after.
    let sink = renderer.sink(
      through: { generation, _, present in
        keeps.record(generation == 2)
        present()
        return true
      },
      lands: { keep in
        if keeps.last == true {
          keep()
        }
      }
    )
    for generation in [UInt32(1), 2] {
      keeps.record(true)
      let (shown, show) = AsyncStream<Void>.makeStream()
      try #require(sink.draw(picture, PictureTag(generation: generation, frame: 1, qp: 22)) { _, _ in show.yield() })
      var landing = shown.makeAsyncIterator()
      await landing.next()
    }
    #expect(kept.all == [true])
  }

  // Hung on a texture, notes as the texture goes whether the cache it came from is still there.
  private final class Parting {
    private weak var cache: CVMetalTextureCache?
    private let kept: Recorder<Bool>

    init(from cache: CVMetalTextureCache, _ kept: Recorder<Bool>) {
      self.cache = cache
      self.kept = kept
    }

    deinit {
      kept.record(cache != nil)
    }
  }

  @Test(
    "a picture on its way lets each of its textures go while the cache they came from is still there",
    .enabled(if: MTLCreateSystemDefaultDevice() != nil)
  )
  func texturesGoBeforeCache() throws {
    let kept = Recorder<Bool>()
    var inUse: PictureRenderer.InUse?
    do {
      let device = try #require(MTLCreateSystemDefaultDevice())
      let picture = try #require(Self.picture())
      var made: CVMetalTextureCache?
      CVMetalTextureCacheCreate(nil, nil, device, nil, &made)
      let cache = try #require(made)
      let planes = try [MTLPixelFormat.r8Unorm, .rg8Unorm].enumerated()
        .map { plane, format in
          var made: CVMetalTexture?
          CVMetalTextureCacheCreateTextureFromImage(nil, cache, picture, nil, format, 64, 40, plane, &made)
          let texture = try #require(made)
          let parting = Parting(from: cache, kept)
          let key = Unmanaged.passUnretained(parting)
            .toOpaque()
          objc_setAssociatedObject(texture, key, parting, .OBJC_ASSOCIATION_RETAIN)
          return texture
        }
      inUse = PictureRenderer.InUse(picture, planes: (planes[0], planes[1]), of: cache)
    }
    #expect(inUse != nil && kept.all.isEmpty)
    inUse = nil
    #expect(kept.all == [true, true])
  }

  // A small 4:4:4 picture, as the decoder hands them over.
  private static func picture() -> CVPixelBuffer? {
    let attributes = [kCVPixelBufferIOSurfacePropertiesKey: [:] as CFDictionary] as CFDictionary
    var buffer: CVPixelBuffer?
    let status = CVPixelBufferCreate(nil, 64, 40, kCVPixelFormatType_444YpCbCr8BiPlanarVideoRange, attributes, &buffer)
    return status == kCVReturnSuccess ? buffer : nil
  }
}
