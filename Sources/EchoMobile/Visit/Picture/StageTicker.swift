#if os(iOS)
  import QuartzCore
  import UIKit

  /// The screen's refreshes, for what the stage steps while it runs, as a coast, a glide or a zoom: from the window's
  /// scene where the system offers it, and otherwise from a display link of its own, at the rates it was made for. It
  /// runs only between ``start(in:)`` and ``stop()``. A debug build counts a zoom's frames, those that came late among
  /// them, and logs them as it stops, so a run says how smooth the zoom was; each frame also marks a point of interest
  /// with how long it took and how long it had, so a trace shows which came late.
  final class StageTicker: NSObject {
    /// At most 60 refreshes a second, as most Macs' displays refresh 60 times a second, and no fewer than 30, which
    /// still steps smoothly: for a coast or a glide.
    static let steady = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
    /// The display's top rate, and no less than 60: for a zoom, which follows the fingers at up to 120 frames a second
    /// on a ProMotion screen however few the stream's pictures are.
    static let top = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)

    /// Called on each refresh while it runs, with the link, whose times are the refresh's.
    var tick: (CADisplayLink) -> Void = { _ in }
    private let rates: CAFrameRateRange
    private var link: CADisplayLink?
    #if DEBUG
      private let counts: Bool
      private var last: CFTimeInterval?
      private var frames = 0
      private var late = 0
      private var worst: CFTimeInterval = 0
      // A frame later than this, a little past 16.7 ms, came after a refresh of a 60 Hz screen was missed: it is late.
      private static let lateAfter = 1.0 / 60 * 1.05
      private static let millisecondsPerSecond = 1000.0
      private static let microsecondsPerSecond = 1_000_000.0
    #endif

    /// Creates the refreshes, not yet running.
    ///
    /// - Parameters:
    ///   - rates: The rates it asks for.
    ///   - counts: Whether a debug build counts its frames as a zoom's.
    init(rates: CAFrameRateRange = steady, counts: Bool = false) {
      self.rates = rates
      #if DEBUG
        self.counts = counts
      #endif
    }

    /// Starts it, if it isn't running.
    ///
    /// - Parameter scene: The scene of the window the stage is in.
    func start(in scene: UIWindowScene?) {
      guard link == nil else {
        return
      }
      var made: CADisplayLink?
      if #available(iOS 27, *) {
        made = scene?.displayLink(target: self, selector: #selector(step(_:)))
      }
      let link = made ?? CADisplayLink(target: self, selector: #selector(step(_:)))
      link.preferredFrameRateRange = rates
      link.add(to: .main, forMode: .common)
      self.link = link
      #if DEBUG
        (last, frames, late, worst) = (nil, 0, 0, 0)
      #endif
    }

    /// Whether it runs.
    var running: Bool {
      link != nil
    }

    /// Stops it.
    func stop() {
      guard let link else {
        return
      }
      link.invalidate()
      self.link = nil
      #if DEBUG
        if counts {
          let worstMilliseconds = worst * Self.millisecondsPerSecond
          Log.zoom.notice(
            """
            A zoom drew \(self.frames, privacy: .public) frames, \(self.late, privacy: .public) of them late, \
            the worst \(worstMilliseconds, format: .fixed(precision: 1), privacy: .public) ms
            """
          )
        }
      #endif
    }

    @objc private func step(_ link: CADisplayLink) {
      tick(link)
      #if DEBUG
        if counts {
          count(link)
        }
      #endif
    }

    #if DEBUG
      private func count(_ link: CADisplayLink) {
        defer {
          last = link.timestamp
        }
        guard let last else {
          return
        }
        let took = link.timestamp - last
        frames += 1
        late += took > Self.lateAfter ? 1 : 0
        worst = max(worst, took)
        let tookMicroseconds = Int(took * Self.microsecondsPerSecond)
        let had = Int((link.targetTimestamp - link.timestamp) * Self.microsecondsPerSecond)
        Log.signposter.emitEvent("Frame", "took \(tookMicroseconds, privacy: .public) had \(had, privacy: .public)")
      }
    #endif
  }
#endif
