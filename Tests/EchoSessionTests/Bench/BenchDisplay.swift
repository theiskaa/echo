#if DEBUG
  import CoreVideo
  import Dispatch
  import EchoLink
  import Synchronization

  @testable import EchoViewer

  /// The bench viewer's screen: a picture handed over lands on the glass at the next refresh after a GPU's few
  /// milliseconds, as a Metal layer's present does, and says so on no particular thread.
  final class BenchDisplay: Sendable {
    private static let render: UInt64 = 2_000_000
    private let refresh: UInt64
    private let epoch = HostTime.now()
    private let ledger: BenchLedger
    private let landing = DispatchQueue(label: "bench.display", qos: .userInteractive)

    /// A screen refreshing this many times a second.
    init(hertz: UInt64, ledger: BenchLedger) {
      refresh = 1_000_000_000 / hertz
      self.ledger = ledger
    }

    var sink: PictureSink {
      PictureSink { [self] _, tag, done in
        let now = HostTime.now()
        let ready = now + Self.render - epoch
        let landed = epoch + (ready / refresh + 1) * refresh
        landing.asyncAfter(deadline: .now() + .nanoseconds(Int(landed - now))) {
          self.ledger.shown(tag, at: landed)
          done(landed, true)
        }
        return true
      }
    }
  }
#endif
