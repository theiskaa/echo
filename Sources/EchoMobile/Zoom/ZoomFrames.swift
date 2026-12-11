#if os(iOS)
  import QuartzCore

  /// The screen's refreshes while a zoom is under way, from its start until it comes to rest or stops, which its settle
  /// steps on: the zoom asks for the display's top rate meanwhile, so on a ProMotion screen the picture follows the
  /// fingers at up to 120 frames a second however few the stream's pictures are. A debug build also counts the frames
  /// that came late and logs them once the zoom ends, so a run on a device says how smooth it was.
  final class ZoomFrames {
    /// Called on each refresh while the zoom is under way, as its settle steps on them.
    var tick: (CADisplayLink) -> Void = { _ in }
    private var link: CADisplayLink?
    #if DEBUG
      private var last: CFTimeInterval?
      private var frames = 0
      private var late = 0
      private var worst: CFTimeInterval = 0
    #endif

    // The rates the zoom asks for: the display's top one, and no less than 60.
    private static let rates = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
    #if DEBUG
      // A frame later than this, a little past 16.7 ms, came after a refresh of a 60 Hz screen was missed: it is late.
      private static let lateAfter = 1.0 / 60 * 1.05
      private static let millisecondsPerSecond = 1000.0
    #endif

    /// A zoom began.
    func start() {
      guard link == nil else {
        return
      }
      let link = CADisplayLink(target: self, selector: #selector(refreshed))
      link.preferredFrameRateRange = Self.rates
      link.add(to: .main, forMode: .common)
      self.link = link
      #if DEBUG
        (last, frames, late, worst) = (nil, 0, 0, 0)
      #endif
    }

    /// The zoom came to rest or stopped.
    func stop() {
      guard let link else {
        return
      }
      link.invalidate()
      self.link = nil
      #if DEBUG
        let worstMilliseconds = worst * Self.millisecondsPerSecond
        Log.zoom.notice(
          """
          A zoom drew \(self.frames, privacy: .public) frames, \(self.late, privacy: .public) of them late, \
          the worst \(worstMilliseconds, format: .fixed(precision: 1), privacy: .public) ms
          """
        )
      #endif
    }

    @objc private func refreshed(_ link: CADisplayLink) {
      tick(link)
      #if DEBUG
        if let last {
          let took = link.timestamp - last
          frames += 1
          late += took > Self.lateAfter ? 1 : 0
          worst = max(worst, took)
        }
        last = link.timestamp
      #endif
    }
  }
#endif
