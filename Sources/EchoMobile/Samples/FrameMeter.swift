#if DEBUG && os(iOS)
  import QuartzCore

  /// A debug build's meter of the main thread's frames on a sample's live stage, launched with `-frames YES`: each
  /// refresh it marks a point of interest with how long the frame took and how long it had, in microseconds, so a
  /// trace shows which frames came late while the fingers moved. It measures for the rest of the launch.
  final class FrameMeter {
    private var link: CADisplayLink?
    private var last: CFTimeInterval?

    /// Starts measuring.
    func start() {
      let link = CADisplayLink(target: self, selector: #selector(refreshed))
      link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
      link.add(to: .main, forMode: .common)
      self.link = link
    }

    @objc private func refreshed(_ link: CADisplayLink) {
      defer {
        last = link.timestamp
      }
      guard let last else {
        return
      }
      let took = Int((link.timestamp - last) * 1_000_000)
      let had = Int((link.targetTimestamp - link.timestamp) * 1_000_000)
      Log.signposter.emitEvent("Frame", "took \(took, privacy: .public) had \(had, privacy: .public)")
    }
  }
#endif
