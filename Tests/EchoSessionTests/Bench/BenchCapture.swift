#if DEBUG
  import CoreVideo
  import Dispatch
  import EchoLink
  import EchoWire
  import Foundation
  import Synchronization

  @testable import EchoHost

  /// A capture stream of the bench's made-up screen: a tick every 60th of a second draws what changed into a new
  /// picture of the part and size asked for, and hands it to the picture on its queue with the time it was drawn, as
  /// ScreenCaptureKit does.
  final class BenchCapture: Sendable {
    private struct Shape {
      var width: Int
      var height: Int
      var origin: CGPoint
      var pool: CVPixelBufferPool?
      // Whether the next tick hands over the whole picture, as a stream's first after it starts or changes part does.
      var fresh = true
    }

    private static let every = DispatchTimeInterval.nanoseconds(16_666_667)
    private let scene: BenchScene
    private let queue: DispatchSerialQueue
    private let deliver: Streaming.Deliver
    private let shape: Mutex<Shape>
    private let timer = Mutex<DispatchSourceTimer?>(nil)
    private let ticking = DispatchQueue(label: "bench.capture", qos: .userInteractive)

    init(_ plan: Streaming.Plan, scene: BenchScene, queue: DispatchSerialQueue, deliver: @escaping Streaming.Deliver) {
      self.scene = scene
      self.queue = queue
      self.deliver = deliver
      shape = Mutex(Self.shape(plan.size, plan.region, scene: scene))
    }

    /// The stream as the picture uses it.
    var stream: Streaming.Stream {
      Streaming.Stream(
        start: { self.start() },
        resize: { size, region in
          self.shape.withLock { $0 = Self.shape(size, region, scene: self.scene) }
          return true
        },
        hide: { _ in true },
        stop: { self.stop() }
      )
    }

    private func start() {
      shape.withLock { $0.fresh = true }
      let source = DispatchSource.makeTimerSource(flags: .strict, queue: ticking)
      source.schedule(deadline: .now(), repeating: Self.every, leeway: .nanoseconds(0))
      source.setEventHandler { [weak self] in self?.tick() }
      timer.withLock { $0 = source }
      source.resume()
    }

    private func stop() {
      timer.withLock { timer in
        timer?.cancel()
        timer = nil
      }
    }

    private func tick() {
      let now = HostTime.now()
      let shape = shape.withLock { shape in
        defer { shape.fresh = false }
        return shape
      }
      guard
        let (picture, rects) = scene.tick(
          into: {
            var buffer: CVPixelBuffer?
            guard let pool = shape.pool else {
              return nil
            }
            CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
            return buffer
          },
          origin: shape.origin,
          whole: shape.fresh,
          at: now
        )
      else {
        return
      }
      let changed = ChangedArea(rects, width: shape.width, height: shape.height)
      let box = Captured(picture: picture, at: now, changed: changed)
      let deliver = deliver
      queue.async {
        deliver(box.picture, box.at, box.changed)
      }
    }

    private static func pixels(_ value: Double) -> Double {
      value.rounded()
    }

    // The size and part a stream captures: a part is drawn at the screen's own scale, so its pixels are the screen's.
    private static func shape(_ size: StreamSize, _ region: Region?, scene: BenchScene) -> Shape {
      let origin = region.map {
        CGPoint(
          x: Self.pixels(Double($0.x) / 65_535.0 * Double(scene.width)),
          y: Self.pixels(Double($0.y) / 65_535.0 * Double(scene.height))
        )
      }
      let attributes: [String: Any] = [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        kCVPixelBufferWidthKey as String: size.width,
        kCVPixelBufferHeightKey as String: size.height,
        kCVPixelBufferIOSurfacePropertiesKey as String: [:] as [String: Any],
      ]
      var pool: CVPixelBufferPool?
      CVPixelBufferPoolCreate(nil, nil, attributes as CFDictionary, &pool)
      return Shape(width: size.width, height: size.height, origin: origin ?? .zero, pool: pool)
    }
  }
#endif
