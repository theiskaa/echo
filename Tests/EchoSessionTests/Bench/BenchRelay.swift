#if DEBUG
  import Darwin
  import Foundation
  import Synchronization

  /// A UDP relay on loopback between the bench's viewer and its shared Mac that holds each way to a modelled link: a
  /// rate that can change on a plan, a bottleneck queue that drops what overflows it, a one-way delay and a jitter that
  /// never reorders, so QUIC's own pacing, loss recovery and congestion control meet the link for real. Each way's
  /// packets leave in the order they came.
  final class BenchRelay: Sendable {
    /// One way of the link.
    struct Way: Sendable {
      /// Bytes a second; nil carries all at once.
      var rate: Double?
      /// The rate from these many seconds into the run on: a fall, then a recovery.
      var changes: [(after: Double, rate: Double?)] = []
      /// The one-way delay, in milliseconds.
      var delay = 0.0
      /// The most a packet is held beyond the delay, at random, in milliseconds; never out of order.
      var jitter = 0.0
      /// The most bytes the bottleneck queues before it drops, as a router's buffer; a quarter second of the rate
      /// unless said.
      var queue: Int?
      /// Stalls, as Wi-Fi's retries and power saving make them: on average this often, in seconds, the way holds
      /// everything for up to `most` milliseconds, at random, then lets it go at once, in order. None unless said.
      var stalls: (every: Double, most: Double)?
    }

    private struct Held {
      let at: UInt64
      let bytes: [UInt8]
      let to: sockaddr_in
      let socket: Int32
    }

    private struct Direction {
      var way: Way
      var free: UInt64 = 0
      var last: UInt64 = 0
      var held: [Held] = []
      var dropped = 0
      // When the next stall starts, and until when the one now holds, in uptime nanoseconds.
      var stallAt: UInt64?
      var stalledUntil: UInt64 = 0
    }

    private struct State {
      var forth: Direction
      var back: Direction
      var client: sockaddr_in?
      var stopped = false
    }

    /// The port the viewer dials.
    let port: UInt16
    private let listener: Int32
    private let upstream: Int32
    private let target: sockaddr_in
    private let state: Mutex<State>
    private let start = Mutex(Date())

    /// A relay from a port of its own to the shared Mac's.
    ///
    /// - Parameters:
    ///   - host: The shared Mac's port on loopback.
    ///   - forth: The way from the viewer to the shared Mac.
    ///   - back: The way back, which carries the pictures.
    init?(to host: UInt16, forth: Way, back: Way) {
      let listener = socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP)
      let upstream = socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP)
      guard listener >= 0, upstream >= 0 else {
        return nil
      }
      var size: Int32 = 8 << 20
      for fd in [listener, upstream] {
        setsockopt(fd, SOL_SOCKET, SO_RCVBUF, &size, socklen_t(MemoryLayout<Int32>.size))
        setsockopt(fd, SOL_SOCKET, SO_SNDBUF, &size, socklen_t(MemoryLayout<Int32>.size))
      }
      var local = Self.address(port: 0)
      let bound = withUnsafePointer(to: &local) {
        $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
          bind(listener, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
        }
      }
      guard bound == 0 else {
        return nil
      }
      var named = sockaddr_in()
      var length = socklen_t(MemoryLayout<sockaddr_in>.size)
      _ = withUnsafeMutablePointer(to: &named) {
        $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { getsockname(listener, $0, &length) }
      }
      self.listener = listener
      self.upstream = upstream
      port = UInt16(bigEndian: named.sin_port)
      target = Self.address(port: host)
      state = Mutex(State(forth: Direction(way: forth), back: Direction(way: back)))
    }

    /// Starts relaying, on a thread of its own.
    func run() {
      let thread = Thread { [self] in loop() }
      thread.qualityOfService = .userInteractive
      thread.start()
    }

    /// The rate's changes count from now.
    func begin() {
      let now = Date()
      start.withLock { $0 = now }
    }

    /// Stops relaying.
    func stop() {
      state.withLock { $0.stopped = true }
    }

    /// How many packets each way's queue dropped.
    var dropped: (forth: Int, back: Int) {
      state.withLock { ($0.forth.dropped, $0.back.dropped) }
    }

    private func loop() {
      var buffer = [UInt8](repeating: 0, count: 65_536)
      while !state.withLock({ $0.stopped }) {
        let now = Self.now()
        let next = release(at: now)
        let wait = next.map { Int32(max(0, min(5, ($0 > now ? $0 - now : 0) / 1_000_000))) } ?? 5
        var watched = [
          pollfd(fd: listener, events: Int16(POLLIN), revents: 0),
          pollfd(fd: upstream, events: Int16(POLLIN), revents: 0),
        ]
        guard poll(&watched, 2, wait) > 0 else {
          continue
        }
        if watched[0].revents & Int16(POLLIN) != 0 {
          var from = sockaddr_in()
          let count = Self.receive(listener, &buffer, &from)
          if count > 0 {
            state.withLock { $0.client = from }
            hold(Array(buffer[0..<count]), forth: true, to: target, on: upstream)
          }
        }
        if watched[1].revents & Int16(POLLIN) != 0 {
          var from = sockaddr_in()
          let count = Self.receive(upstream, &buffer, &from)
          if count > 0, let client = state.withLock({ $0.client }) {
            hold(Array(buffer[0..<count]), forth: false, to: client, on: listener)
          }
        }
      }
      close(listener)
      close(upstream)
    }

    // A packet joins its way's bottleneck: it leaves once the bytes before it have, at the rate then, and arrives after
    // the delay and its jitter, never before the one before it; a full queue drops it.
    private func hold(_ bytes: [UInt8], forth: Bool, to: sockaddr_in, on socket: Int32) {
      let now = Self.now()
      let began = start.withLock { $0 }
      let wall = Date()
      let elapsed = wall.timeIntervalSince(began)
      state.withLock { state in
        var direction = forth ? state.forth : state.back
        defer {
          if forth {
            state.forth = direction
          } else {
            state.back = direction
          }
        }
        let rate = direction.way.changes.last { elapsed >= $0.after }?.rate ?? direction.way.rate
        var departs = now
        if let rate {
          let limit = Double(direction.way.queue ?? max(64_000, Int(rate / 4)))
          let queued = Double(direction.free > now ? direction.free - now : 0) / 1e9 * rate
          guard queued + Double(bytes.count) <= limit else {
            direction.dropped += 1
            return
          }
          departs = max(now, direction.free) + UInt64(Double(bytes.count) / rate * 1e9)
          direction.free = departs
        }
        let jitter = direction.way.jitter > 0 ? Double.random(in: 0...direction.way.jitter) : 0
        if let stalls = direction.way.stalls {
          let next = direction.stallAt ?? now + Self.wait(every: stalls.every)
          if now >= next {
            direction.stalledUntil = now + UInt64(Double.random(in: (stalls.most / 4)...stalls.most) * 1e6)
            direction.stallAt = now + Self.wait(every: stalls.every)
          } else {
            direction.stallAt = next
          }
        }
        let freed = max(departs, direction.stalledUntil)
        let arrives = max(freed + UInt64((direction.way.delay + jitter) * 1e6), direction.last)
        direction.last = arrives
        direction.held.append(Held(at: arrives, bytes: bytes, to: to, socket: socket))
      }
    }

    // Sends what is due; returns when the next is.
    private func release(at now: UInt64) -> UInt64? {
      let due = state.withLock { state -> [Held] in
        var due: [Held] = []
        for forth in [true, false] {
          var direction = forth ? state.forth : state.back
          let count = direction.held.prefix { $0.at <= now }.count
          due += direction.held.prefix(count)
          direction.held.removeFirst(count)
          if forth {
            state.forth = direction
          } else {
            state.back = direction
          }
        }
        return due
      }
      for packet in due {
        var to = packet.to
        _ = packet.bytes.withUnsafeBytes { bytes in
          withUnsafePointer(to: &to) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
              sendto(packet.socket, bytes.baseAddress, bytes.count, 0, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
          }
        }
      }
      let next = state.withLock { [$0.forth.held.first?.at, $0.back.held.first?.at] }
      return next.compactMap { $0 }
        .min()
    }

    private static func receive(_ socket: Int32, _ buffer: inout [UInt8], _ from: inout sockaddr_in) -> Int {
      var length = socklen_t(MemoryLayout<sockaddr_in>.size)
      let capacity = buffer.count
      return buffer.withUnsafeMutableBytes { bytes in
        withUnsafeMutablePointer(to: &from) {
          $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
            recvfrom(socket, bytes.baseAddress, capacity, 0, $0, &length)
          }
        }
      }
    }

    private static func address(port: UInt16) -> sockaddr_in {
      var address = sockaddr_in()
      address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
      address.sin_family = sa_family_t(AF_INET)
      address.sin_port = port.bigEndian
      address.sin_addr.s_addr = inet_addr("127.0.0.1")
      return address
    }

    // A wait drawn as the time between events that come on average this often, in seconds, as nanoseconds.
    private static func wait(every: Double) -> UInt64 {
      UInt64(-log(Double.random(in: 0.001...1)) * every * 1e9)
    }

    private static func now() -> UInt64 {
      clock_gettime_nsec_np(CLOCK_UPTIME_RAW)
    }
  }
#endif
