import CoreVideo
import Dispatch
import EchoWire
import Synchronization

@testable import EchoHost

/// A capture and an encoder a test drives: it says which windows the capture lists and what its streams take, holds
/// the calls it wants to act between, and reads, as events, everything the picture asks of them.
final class FakeStreams: Sendable {
  /// A call the picture waits on.
  enum Call: Hashable, Sendable {
    case list
    case start
    case resize
    case hide
    case stop
    case sleep
    case encode
    case snapshot
  }

  /// A call held until the test lets it go on.
  struct Gate: Sendable {
    fileprivate let wake: AsyncStream<Void>.Continuation

    /// Lets the call go on.
    func open() {
      wake.yield()
    }
  }

  /// What the picture asked, in order.
  enum Event: Sendable {
    /// A listing, with the windows it was to look for.
    case listed(Set<UInt32>)
    /// A stream made, by its number, with the windows it leaves out.
    case opened(Int, leavingOut: Set<UInt32>)
    case started(Int)
    case resized(Int, width: Int, height: Int)
    /// A running stream given a new filter, with the windows it leaves out from now.
    case hid(Int, Set<UInt32>)
    case stopped(Int)
    /// A picture of a stream taken afresh, by the stream's number.
    case snapshot(Int)
    case encoding(EncodeRequest)
    /// A held encode answered, by its request's number: what it brought is on the capture queue from now.
    case answered(UInt32)
    /// A held call that waits, with how long a sleep was asked for.
    case waiting(Call, for: Duration, Gate)
    /// A held call whose task was cancelled before it, so it never waits, with how long a sleep was asked for.
    case cancelled(Call, for: Duration)
  }

  private struct Open {
    let queue: DispatchSerialQueue
    let deliver: Streaming.Deliver
    let stopped: @Sendable (HostError) async -> Void
  }

  /// A display's side in pixels, small enough that a picture of it costs nothing.
  static let side = (width: 64, height: 48)

  /// The windows the capture doesn't list, as one just coming up.
  let unlisted = Mutex<Set<UInt32>>([])
  /// How many listings fail before they work.
  let failedListings = Mutex(0)
  /// Whether a stream starts when asked, takes a new size, and takes a new filter.
  let starts = Mutex<HostError?>(nil)
  let resizes = Mutex(true)
  let takesFilters = Mutex(true)
  /// Whether an encoder can be made, how many were, and how many encodes fail before they work.
  let makesEncoder = Mutex(true)
  let encodersMade = Mutex(0)
  let failedEncodes = Mutex(0)
  /// Whether a picture can be converted, and how many converters were made.
  let converts = Mutex(true)
  let convertersMade = Mutex(0)
  /// Whether a stream gives a picture taken afresh when asked.
  let snapshots = Mutex(true)
  /// Whether the frames encoded decode alone when asked to, as an encoder does, or never.
  let makesKeyFrames = Mutex(true)
  /// Calls that, once held, wait for their gate even as their task is cancelled, as a ScreenCaptureKit call that never
  /// answers does.
  let deaf = Mutex<Set<Call>>([])
  /// Host time, which only a test moves.
  let now = Mutex<UInt64>(0)
  /// Each display's size in points, which a test changes as the display's scaling changes.
  let points = Mutex(CGSize(width: 32, height: 24))

  private let held = Mutex<Set<Call>>([.sleep])
  private let opened = Mutex<[Open]>([])
  // Each stream's size now, by its number.
  private let sizes = Mutex<[Int: StreamSize]>([:])
  private let log = Mutex<[Event]>([])
  private let events: AsyncStream<Event>
  private let report: AsyncStream<Event>.Continuation

  init() {
    (events, report) = AsyncStream.makeStream()
  }

  /// Holds every call of a kind from now, until its gate is opened. Sleeps are always held.
  func hold(_ call: Call) {
    _ = held.withLock { $0.insert(call) }
  }

  /// Lets calls of a kind through again.
  func letThrough(_ call: Call) {
    _ = held.withLock { $0.remove(call) }
  }

  /// Everything asked so far.
  var asked: [Event] {
    log.withLock { $0 }
  }

  /// The filters running streams were given so far.
  var filters: [Set<UInt32>] {
    asked.compactMap { event in
      if case .hid(_, let windows) = event { windows } else { nil }
    }
  }

  /// How many streams were made, and how many encodes asked for, so far.
  var streams: Int {
    opened.withLock { $0.count }
  }

  var encodes: Int {
    asked.count { event in
      if case .encoding = event { true } else { false }
    }
  }

  /// The next event `match` takes, skipping others.
  func next<Value>(_ match: (Event) -> Value?) async -> Value? {
    for await event in events {
      if let value = match(event) {
        return value
      }
    }
    return nil
  }

  /// The gate of the next held call of a kind.
  func waiting(_ call: Call) async -> Gate? {
    await next { event in
      if case .waiting(call, _, let gate) = event { gate } else { nil }
    }
  }

  /// The gates of the next held call of a kind and of the deadline it is waited for with, which come in either order.
  func held(_ call: Call, until limit: Duration) async -> (Gate?, Gate?) {
    var held: Gate?
    var deadline: Gate?
    while held == nil || deadline == nil {
      switch await next({ $0 }) {
      case .waiting(call, _, let gate): held = gate
      case .waiting(.sleep, limit, let gate): deadline = gate
      case nil: return (held, deadline)
      default: continue
      }
    }
    return (held, deadline)
  }

  /// The gate of the next sleep of exactly this long.
  func sleeping(_ duration: Duration) async -> Gate? {
    await next { event in
      if case .waiting(.sleep, duration, let gate) = event { gate } else { nil }
    }
  }

  /// Waits until this many sleeps of exactly this long were asked for since the first, in whatever order they came.
  ///
  /// - Returns: The gates of those that wait. One whose task was cancelled before it has none.
  func sleeps(_ count: Int, of duration: Duration) async -> [Gate] {
    var gates: [Gate] {
      asked.compactMap { event in
        if case .waiting(.sleep, duration, let gate) = event { gate } else { nil }
      }
    }
    var cancelled: Int {
      asked.count { event in
        if case .cancelled(.sleep, duration) = event { true } else { false }
      }
    }
    while gates.count + cancelled < count {
      guard await next({ $0 }) != nil else {
        break
      }
    }
    return gates
  }

  /// Waits until a held encode answered, and says which.
  @discardableResult
  func answered() async -> UInt32? {
    await next { event in
      if case .answered(let id) = event { id } else { nil }
    }
  }

  /// Waits until a stream stops, and says which.
  func stopped() async -> Int? {
    await next { event in
      if case .stopped(let stream) = event { stream } else { nil }
    }
  }

  /// A new picture from a stream, the whole of it changed, delivered on the capture queue as ScreenCaptureKit does:
  /// returns once the picture has dealt with it.
  func capture(from stream: Int, width: Int = FakeStreams.side.width, height: Int = FakeStreams.side.height) async {
    guard let open = opened.withLock({ $0.indices.contains(stream - 1) ? $0[stream - 1] : nil }) else {
      return
    }
    var made: CVPixelBuffer?
    CVPixelBufferCreate(nil, width, height, kCVPixelFormatType_32BGRA, nil, &made)
    guard let made else {
      return
    }
    // Handed to the capture queue and never touched here again.
    nonisolated(unsafe) let picture = made
    let at = now.withLock { $0 }
    await withCheckedContinuation { dealt in
      open.queue.async {
        open.deliver(picture, at, ChangedArea(nil, width: width, height: height))
        dealt.resume()
      }
    }
  }

  /// macOS stops a stream, as when the person clicks Stop Sharing: returns once the picture has dealt with it.
  func stop(_ stream: Int, because reason: HostError) async {
    await opened.withLock { $0.indices.contains(stream - 1) ? $0[stream - 1] : nil }?
      .stopped(reason)
  }

  /// Returns once everything already handed to the capture queue has run.
  func drained(_ stream: Int) async {
    guard let open = opened.withLock({ $0.indices.contains(stream - 1) ? $0[stream - 1] : nil }) else {
      return
    }
    await withCheckedContinuation { drained in
      open.queue.async { drained.resume() }
    }
  }

  var streaming: Streaming {
    Streaming(
      list: { hiding async throws(HostError) in
        self.note(.listed(hiding))
        await self.pass(.list)
        if Self.spend(self.failedListings) {
          throw .captureFailed
        }
        return self.listing(of: hiding)
      },
      open: { plan, queue, deliver, stopped in
        let number = self.opened.withLock { opened in
          opened.append(Open(queue: queue, deliver: deliver, stopped: stopped))
          return opened.count
        }
        self.sizes.withLock { $0[number] = plan.size }
        self.note(.opened(number, leavingOut: plan.hiding.hidden))
        return self.stream(number)
      },
      converter: { _ in
        self.convertersMade.withLock { $0 += 1 }
        return { picture in self.converts.withLock { $0 } ? picture : nil }
      },
      encoder: { _ in
        guard self.makesEncoder.withLock({ $0 }) else {
          return nil
        }
        self.encodersMade.withLock { $0 += 1 }
        return { _, request, done in self.encode(request, done) }
      },
      now: { self.now.withLock { $0 } },
      pause: { duration in
        guard await self.pass(.sleep, for: duration) else {
          throw CancellationError()
        }
      }
    )
  }

  private func stream(_ number: Int) -> Streaming.Stream {
    Streaming.Stream(
      start: { () async throws(HostError) in
        await self.pass(.start)
        if let error = self.starts.withLock({ $0 }) {
          throw error
        }
        self.note(.started(number))
      },
      resize: { size, _ in
        await self.pass(.resize)
        self.note(.resized(number, width: size.width, height: size.height))
        let resizes = self.resizes.withLock { $0 }
        if resizes {
          self.sizes.withLock { $0[number] = size }
        }
        return resizes
      },
      hide: { listing in
        await self.pass(.hide)
        guard self.takesFilters.withLock({ $0 }) else {
          return false
        }
        self.note(.hid(number, listing.hidden))
        return true
      },
      stop: {
        await self.pass(.stop)
        self.note(.stopped(number))
      },
      snapshot: {
        self.note(.snapshot(number))
        await self.pass(.snapshot)
        guard self.snapshots.withLock({ $0 }), let size = self.sizes.withLock({ $0[number] }) else {
          return nil
        }
        var made: CVPixelBuffer?
        CVPixelBufferCreate(nil, size.width, size.height, kCVPixelFormatType_32BGRA, nil, &made)
        return made
      }
    )
  }

  private func listing(of hiding: Set<UInt32>) -> Listing {
    let displays = [UInt32(1), 2].map { id in
      Listing.Display(id: id, points: { self.points.withLock { $0 } }, pixels: { Self.side })
    }
    let found = hiding.subtracting(unlisted.withLock { $0 })
    return Listing(displays: displays, hidden: found, screen: Screen(displays: [], hidden: [], names: [:]))
  }

  // An encode answers at once, on the caller's thread as the encoder's own may, unless encodes are held.
  private func encode(_ request: EncodeRequest, _ done: @escaping @Sendable (EncodedFrame?) -> Void) {
    note(.encoding(request))
    let frame =
      Self.spend(failedEncodes)
      ? nil
      : EncodedFrame(
        id: request.id,
        generation: request.generation,
        qp: request.qp,
        isKey: request.key && makesKeyFrames.withLock { $0 },
        isSharpening: request.sharpening,
        parameterSets: [],
        units: Data([0, 0, 0, 1, 2]),
        capturedAt: request.capturedAt,
        encodedAt: now.withLock { $0 }
      )
    guard held.withLock({ $0.contains(.encode) }) else {
      done(frame)
      return
    }
    let (wakes, wake) = AsyncStream<Void>.makeStream()
    note(.waiting(.encode, for: .zero, Gate(wake: wake)))
    // Unstructured: the encoder's own thread, which answers once the test opens the gate.
    Task {
      for await _ in wakes {
        done(frame)
        self.note(.answered(request.id))
        return
      }
    }
  }

  private func note(_ event: Event) {
    log.withLock { $0.append(event) }
    report.yield(event)
  }

  // Goes on at once unless calls of this kind are held: then once its gate is opened, or, false, as its task is
  // cancelled; false at once, never held, in a task cancelled before it, as a sleep throws at once there.
  @discardableResult
  private func pass(_ call: Call, for duration: Duration = .zero) async -> Bool {
    guard held.withLock({ $0.contains(call) }) else {
      return true
    }
    guard !Task.isCancelled else {
      note(.cancelled(call, for: duration))
      return false
    }
    let (wakes, wake) = AsyncStream<Void>.makeStream()
    note(.waiting(call, for: duration, Gate(wake: wake)))
    guard !deaf.withLock({ $0.contains(call) }) else {
      // Unstructured: a wait the caller's cancellation never reaches.
      return await Task {
        for await _ in wakes {
          return true
        }
        return false
      }
      .value
    }
    for await _ in wakes {
      return true
    }
    return false
  }

  private static func spend(_ left: borrowing Mutex<Int>) -> Bool {
    left.withLock { left in
      defer { left = max(0, left - 1) }
      return left > 0
    }
  }
}
