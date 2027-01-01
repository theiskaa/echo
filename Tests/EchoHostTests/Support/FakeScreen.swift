import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

/// A screen that sends the frames a test hands it, and counts what the session tells it.
final class FakeScreen: Sendable {
  let finished = Mutex(false)
  let acknowledged = Mutex(0)
  let probes = Mutex<[UInt64]>([])
  let dropped = Mutex<[UInt32]>([])
  let blocked = Mutex<[UInt64]>([])
  let sideSent = Mutex(0)
  let keyFrames = Mutex<[UInt32]>([])
  let caps = Mutex<[FrameCap]>([])
  /// Whether the pointer is in the picture, each time a session says.
  let pointers = Recorder<Bool>()
  let starts = Mutex(0)
  /// The viewports the picture was started for, as the session hands them over.
  let started = Mutex<[Viewport]>([])
  /// The displays a start captures in place of the one asked, as capture picks another when it is gone, in turn.
  let picks = Mutex<[UInt32: UInt32]>([:])
  /// How many times the picture was kept for a next session, and how many sessions took it over.
  let kept = Mutex(0)
  let handedOver = Mutex(0)
  /// Each stop of a kept picture, told as it begins; held until `keptStops` opens, when given.
  let keptStopping = Told<Void>()
  private let keptStops: Release?
  /// Each keeping of the picture, told as it begins; held until `keepings` opens, when given.
  let keeping = Told<Void>()
  private let keepings: Release?
  private let keeps: Bool
  /// How many listings of the displays fail, as a busy capture service may, before they work.
  let failedListings = Mutex(0)
  /// How many listings find no display, as while the display sleeps, before they find one.
  let emptyListings = Mutex(0)
  private let frames = FrameQueue<EncodedFrame>(startsAfresh: { _ in false })
  private let notify: AsyncStream<Notice>.Continuation
  private let notices: AsyncStream<Notice>
  private let ids = Mutex<UInt32>(0)
  private let changes: AsyncStream<Void>
  private let change: AsyncStream<Void>.Continuation
  private let restarts: AsyncStream<Void>
  private let restart: AsyncStream<Void>.Continuation

  /// A screen, whose picture can be kept for the next session when `keeps`; keeping it waits for `keepings` to open,
  /// and stopping a kept picture for `keptStops`, when given, as a slow stream's do.
  init(keeps: Bool = false, keepings: Release? = nil, keptStops: Release? = nil) {
    self.keeps = keeps
    self.keepings = keepings
    self.keptStops = keptStops
    (notices, notify) = AsyncStream.makeStream()
    (changes, change) = AsyncStream.makeStream()
    (restarts, restart) = AsyncStream.makeStream()
  }

  /// The picture, stopped by itself, may run again.
  func mayRestart() {
    restart.yield()
  }

  /// The displays changed, as a display is plugged in.
  func displaysChanged() {
    change.yield()
  }

  var capturing: Capturing {
    Capturing(
      displays: { () throws(HostError) in
        if Self.spend(self.failedListings) {
          throw .captureFailed
        }
        if Self.spend(self.emptyListings) {
          return Displays(firstOf: [])
        }
        return Displays(firstOf: [
          DisplayInfo.retina(id: 1, name: "", width: 1728, height: 1117)
        ])
      },
      start: { viewport, _ in
        self.starts.withLock { $0 += 1 }
        self.started.withLock { $0.append(viewport) }
        return StreamStarted(
          generation: 1,
          display: self.picks.withLock { $0[viewport.display] } ?? viewport.display,
          width: viewport.width,
          height: viewport.height,
          region: viewport.region
        )
      },
      acknowledged: { _, _ in self.acknowledged.withLock { $0 += 1 } },
      probed: { trip, _, _ in self.probes.withLock { $0.append(trip) } },
      dropped: { id in self.dropped.withLock { $0.append(id) } },
      blocked: { at in self.blocked.withLock { $0.append(at) } },
      sideSent: { bytes, _ in self.sideSent.withLock { $0 += bytes } },
      keyFrame: { generation in self.keyFrames.withLock { $0.append(generation) } },
      cap: { cap in self.caps.withLock { $0.append(cap) } },
      showPointer: { self.pointers.record($0) },
      finish: {
        self.finished.withLock { $0 = true }
        self.frames.finish()
        self.notify.finish()
        self.change.finish()
        self.restart.finish()
      },
      frames: frames,
      notices: notices,
      displayChanges: changes,
      restarts: restarts,
      keep: keeps ? keep : nil
    )
  }

  // Takes one of the listings a count holds back, if any are left.
  private static func spend(_ left: borrowing Mutex<Int>) -> Bool {
    left.withLock { left in
      defer { left = max(0, left - 1) }
      return left > 0
    }
  }

  // The same screen kept for the next session, counted.
  private var keep: @Sendable () async -> Kept {
    {
      self.keeping.record(())
      await self.keepings?.wait()
      self.kept.withLock { $0 += 1 }
      return Kept(
        showingPointer: self.pointers.last ?? false,
        finish: {
          self.keptStopping.record(())
          await self.keptStops?.wait()
          self.finished.withLock { $0 = true }
        },
        handOver: {
          self.handedOver.withLock { $0 += 1 }
          return self.capturing
        }
      )
    }
  }

  func send(isKey: Bool, units: Data = Data([0, 0, 0, 1, 2])) {
    let id = ids.withLock { id in
      id += 1
      return id
    }
    frames.put(
      EncodedFrame(
        id: id,
        generation: 1,
        qp: 30,
        isKey: isKey,
        isSharpening: false,
        parameterSets: isKey ? [Data([1])] : [],
        units: units,
        capturedAt: 1,
        encodedAt: 2
      )
    )
  }

  func stop(with notice: Notice) {
    notify.yield(notice)
  }
}
