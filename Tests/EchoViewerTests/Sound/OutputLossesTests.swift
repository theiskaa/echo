import Synchronization
import Testing

@testable import EchoViewer

/// This Mac's default output going away, counted against a pretend set of devices.
struct OutputLossesTests {
  // Devices that are there, and the default among them.
  private final class Devices: Sendable {
    let state = Mutex<(there: Set<UInt32>, current: UInt32?)>(([1, 2], 1))

    func losses() -> OutputLosses {
      OutputLosses(
        current: { self.state.withLock { $0.current } },
        alive: { id in self.state.withLock { $0.there.contains(id) } }
      )
    }
  }

  @Test("the default output going away is counted once, whether the devices or the default are told first")
  func goneCounted() {
    let devices = Devices()
    let losses = devices.losses()
    devices.state.withLock { $0 = ([2], 2) }
    losses.changed()
    #expect(losses.count == 1)
    // Gone, though still read as the default until it moves on.
    devices.state.withLock { $0 = ([1, 2], 1) }
    let again = devices.losses()
    devices.state.withLock { $0 = ([2], 1) }
    again.changed()
    devices.state.withLock { $0.current = 2 }
    again.changed()
    #expect(again.count == 1)
  }

  @Test("a move to another output while the one before is still there isn't counted, nor is a device coming")
  func movesNotCounted() {
    let devices = Devices()
    let losses = devices.losses()
    devices.state.withLock { $0.current = 2 }
    losses.changed()
    devices.state.withLock { $0 = ([1, 2, 3], 3) }
    losses.changed()
    #expect(losses.count == 0)
    devices.state.withLock { $0 = ([1, 2], 2) }
    losses.changed()
    #expect(losses.count == 1)
  }
}
