import Foundation

@testable import EchoHost

extension ModelledLink {
  /// One scroll over the link: the events still to come, in time order, and what the schedule, the encoder and the
  /// link hold between them.
  struct Simulation {
    private enum Event {
      case capture
      case encoded
      case acknowledged(id: UInt32, received: UInt64)
      case probe
      case probed(sent: UInt64, reached: UInt64)
      case wake
    }

    private struct Sent {
      let capturedAt: UInt64
      let arrived: UInt64
      let qp: UInt8
      let sharpening: Bool
      let rate: Int
      let delivered: Int
      let ahead: Int
    }

    private static let millisecond: UInt64 = 1_000_000
    private static let captureEvery: UInt64 = 16_666_667
    private static let probeEvery = 250 * millisecond
    private static let encode = 12 * millisecond
    // Bytes a changed pixel costs at QP 30, about what a scroll of text costs.
    private static let cost = 0.02

    private let link: ModelledLink
    private let changed: Int
    private let start: UInt64
    private let end: UInt64
    // When the radio lets traffic go, each way.
    private let forth: [UInt64]
    private let back: [UInt64]
    private let slowsAt: UInt64?
    private var schedule: FrameSchedule
    private var queue: [(at: UInt64, order: Int, event: Event)] = []
    private var order = 0
    private var encoding: (id: UInt32, capturedAt: UInt64, qp: UInt8, key: Bool, sharpening: Bool)?
    private var newestAt: UInt64
    private var ids: UInt32 = 0
    private var linkFree: UInt64 = 0
    private var out: Set<UInt32> = []
    private var sent: [Sent] = []
    // One wake-up at a time, as the picture keeps one timer: an earlier moment replaces a later one.
    private var wake: UInt64?

    /// A scroll of `changed` pixels every capture for `seconds`, after a still moment, its captures and probes laid
    /// out.
    ///
    /// - Parameters:
    ///   - link: The link it runs over.
    ///   - changed: The pixels each capture changes.
    ///   - seconds: How long the scroll lasts.
    init(link: ModelledLink, changed: Int, seconds: UInt64) {
      self.link = link
      self.changed = changed
      schedule = FrameSchedule(pixels: link.pixels, captureInterval: Self.captureEvery)
      start = 1_000 * Self.millisecond
      end = start + seconds * 1_000 * Self.millisecond
      newestAt = start
      forth = link.radio?.releases(to: end + 10_000 * Self.millisecond, way: 1) ?? []
      back = link.radio?.releases(to: end + 10_000 * Self.millisecond, way: 2) ?? []
      slowsAt = link.slows.map { [start] in start + $0.after * 1_000 * Self.millisecond }
      for capture in stride(from: start, to: end, by: Int(Self.captureEvery)) {
        push(capture, .capture)
      }
      for probe in stride(from: start, to: end + 3_000 * Self.millisecond, by: Int(Self.probeEvery)) {
        push(probe, .probe)
      }
    }

    /// Plays every event in time order, those of one moment in the order they were laid out.
    ///
    /// - Returns: The run, measured over the scroll's second half, once the link has been learned.
    mutating func run() -> Run {
      while let index = queue.indices.min(by: { (queue[$0].at, queue[$0].order) < (queue[$1].at, queue[$1].order) }) {
        let (now, _, event) = queue.remove(at: index)
        handle(event, at: now)
      }
      return measured()
    }

    private mutating func handle(_ event: Event, at now: UInt64) {
      switch event {
      case .capture:
        newestAt = now
        schedule.captured(changed: changed, at: now)
        proceed(now)
      case .wake:
        guard wake == now else {
          return
        }
        wake = nil
        proceed(now)
      case .encoded:
        encoded(at: now)
      case .acknowledged(let id, let received):
        out.remove(id)
        schedule.acknowledged(id, received: received, at: now)
        proceed(now)
      case .probe:
        let reaches = Self.across(max(now, linkFree) + link.oneWay, forth)
        push(Self.across(reaches + link.oneWay, back), .probed(sent: now, reached: reaches))
      case .probed(let sentAt, let reached):
        schedule.probed(now - sentAt, oneWay: reached - sentAt, at: now)
        proceed(now)
      }
    }

    // The frame out of the encoder goes onto the link behind what is still crossing it, and its acknowledgement comes
    // back once it arrived.
    private mutating func encoded(at now: UInt64) {
      guard let frame = encoding else {
        return
      }
      encoding = nil
      let area = frame.key ? link.pixels : changed
      let bytes = Int(300 + Double(area) * Self.cost * pow(1.55, (30 - Double(frame.qp)) / 6))
      let ahead = out.count
      schedule.encoded(
        id: frame.id,
        bytes: bytes,
        qp: frame.qp,
        changed: area,
        sharpened: frame.sharpening,
        key: frame.key,
        at: now
      )
      out.insert(frame.id)
      let departs = max(now, linkFree)
      linkFree = departs + UInt64(Double(bytes) / rate(at: departs) * 1e9)
      let arrives = Self.across(linkFree + link.oneWay, forth)
      sent.append(
        Sent(
          capturedAt: frame.capturedAt,
          arrived: arrives,
          qp: frame.qp,
          sharpening: frame.sharpening,
          rate: schedule.linkRate,
          delivered: schedule.delivered ?? 0,
          ahead: ahead
        )
      )
      push(Self.across(arrives + link.oneWay, back), .acknowledged(id: frame.id, received: arrives))
      proceed(now)
    }

    // What the schedule says next, while the encoder is free: a frame to encode, or a moment to wake at.
    private mutating func proceed(_ now: UInt64) {
      guard encoding == nil else {
        return
      }
      switch schedule.next(at: now) {
      case .new(let qp, let key):
        ids &+= 1
        encoding = (ids, newestAt, qp, key, false)
        push(now + Self.encode, .encoded)
      case .sharpen(let qp):
        ids &+= 1
        encoding = (ids, now, qp, false, true)
        push(now + Self.encode, .encoded)
      case .wait(let until):
        if let until, wake.map({ until < $0 }) ?? true {
          wake = until
          push(until, .wake)
        }
      }
    }

    private mutating func push(_ at: UInt64, _ event: Event) {
      order += 1
      queue.append((at, order, event))
    }

    // The link's rate at a moment, slower from when it slows.
    private func rate(at now: UInt64) -> Double {
      guard let slows = link.slows, let slowsAt, now >= slowsAt else {
        return link.bytesPerSecond
      }
      return slows.bytesPerSecond
    }

    private func measured() -> Run {
      let half = start + (end - start) / 2
      let measured = sent.filter { !$0.sharpening && $0.capturedAt >= half && $0.capturedAt < end }
      let delays = measured.map { Double($0.arrived - $0.capturedAt) / 1e6 }
      let last = measured.filter { $0.capturedAt + 1_000 * Self.millisecond >= end }
      let sharp = sent.first { $0.sharpening && $0.capturedAt >= end && $0.qp <= Sharpening.sharp }
      return Run(
        framesPerSecond: Double(measured.count) / (Double(end - half) / 1e9),
        delay: Self.median(delays) ?? .infinity,
        lastDelay: Self.median(last.map { Double($0.arrived - $0.capturedAt) / 1e6 }) ?? .infinity,
        worstDelay: delays.max() ?? .infinity,
        qp: Self.median(measured.map { Int($0.qp) }) ?? Int(QualityRule.coarsest),
        rate: Self.median(measured.map(\.rate)) ?? 0,
        delivered: Self.median(measured.map(\.delivered)) ?? 0,
        ahead: Self.median(measured.map(\.ahead)) ?? 0,
        sharpAfter: sharp.map { Double($0.arrived - end) / 1e6 }
      )
    }

    // When what reaches the radio at `at` gets across: at its next release, or at once without a radio.
    private static func across(_ at: UInt64, _ releases: [UInt64]) -> UInt64 {
      var low = 0
      var high = releases.count
      while low < high {
        let middle = (low + high) / 2
        if releases[middle] < at {
          low = middle + 1
        } else {
          high = middle
        }
      }
      return low < releases.count ? releases[low] : at
    }

    private static func median<Value: Comparable>(_ values: [Value]) -> Value? {
      let sorted = values.sorted()
      return sorted.isEmpty ? nil : sorted[sorted.count / 2]
    }
  }
}
