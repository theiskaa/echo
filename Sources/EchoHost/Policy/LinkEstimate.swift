import Foundation

/// How fast the link to the viewer delivers, learned from the bytes it delivers, and how fast to send: what it
/// delivers, more while probing for more, less while frames wait in a queue of this Mac's, and cut when that queue
/// grows.
///
/// What the link delivers is timed as BBR samples it: the bytes the viewer received over at least `span`, on its clock,
/// the highest of the last two seconds, or of the last few however old; on a slow link a large frame timed alone counts
/// too, as what it carries at least. On Wi-Fi a frame's trip is mostly the radio holding traffic, not its bytes on
/// the wire, so timing frames one at a time measured the wait: a Mac on 2.4 GHz Wi-Fi whose least round trip was 5 ms
/// and usual one 80–110 ms settled at 250 KB/s, sent one frame a round trip at QP 41–44.
///
/// A queue of this Mac's is the least delay of its frames over about one of the radio's holds, beyond the least delay
/// of the clock probes: a radio delays every frame within a hold but lets the last one through at once, and frames it
/// held arrive together, late all at once and then on time. Probes say no more than the path's least: they travel the
/// same connection, so they wait in the same queues as the frames, and lateness they share is a full link as often as
/// a radio.
///
/// A frame's delay, from when it left to when it arrived, crosses the two Macs' clocks, so only differences count.
struct LinkEstimate {
  // The terminal version measured 0.8 to 3.4 MB/s between two Macs on Wi-Fi; start at the low end and learn upwards.
  static let starting = 800_000
  // A frame the link took only after this long found its queue full: handing one over took 0–3 ms while the link kept
  // up, and 60–310 ms in the seconds its delay spiked, from a Mac on 2.4 GHz Wi-Fi.
  private static let blockedAfter: UInt64 = 20_000_000
  // Never below what a typed letter at 30 Hz needs while the link carries that, never above a fast wired LAN.
  static let rates = 200_000...200_000_000
  // A link that pushed back, a queue or a full link cutting the rate or bytes arriving slower than they left, and has
  // delivered less than the least of `rates` in samples timed `lowFor` apart is sent at what it delivers, down to this:
  // sent faster, its queue only grows (on a modelled 100 KB/s link, pictures came 0.33 s after their capture at the
  // median, against 0.09 s). Not on one sample, which a radio's hold makes as well, nor on a link that never pushed
  // back, whose samples say only what little was sent; and never below what it delivers: a link whose rate fell for a
  // few seconds and came back took longer to go sharp again from a rate cut lower than that.
  static let slowest = 30_000
  private static let lowFor: UInt64 = 2_000_000_000
  // Delivery is timed over at least this long: longer than a hold of a Mac on 2.4 GHz Wi-Fi (80–110 ms), so a clump it
  // lets go at once is counted with the wait before it.
  private static let span: UInt64 = 150_000_000
  // A frame at least this large, a key frame or a sharpening step, is timed alone too: its bytes over its delay beyond
  // the least the probes and the frames sure of their path took. Anything else on the way, a radio's hold or frames
  // ahead, only makes that slower than the link, so it is what the link carries at least. A screen kept still sends no
  // run of frames to time: on a modelled 50 KB/s link nothing was timed through two seconds of typing, the rate stayed
  // at the starting 800 KB/s, and the pictures after came 2.8 s after their capture at the median, against 0.16 s. Such
  // a sample says what a link untimed so far carries, when that is under the least of `rates`; it raises what a link
  // under that delivers only once the link is sent at what it delivers, so that rate comes back up as soon as one frame
  // shows it faster; else it only adds to the samples. Raising a rate already learned, it made a letter typed over a
  // modelled link with jitter go finer and larger, 16 ms slower to show at the 95th percentile, and one over a
  // modelled 200 KB/s link finer by a step or two, 10 ms slower.
  private static let timedAlone = 50_000
  // Samples from the last two seconds, so a link that slows is followed quickly.
  private static let memory: UInt64 = 2_000_000_000
  // The rate is read from at least this many recent samples, however old: two seconds of typing, which times nothing,
  // would otherwise forget what a scroll learned.
  private static let kept = 8
  // A span sent at less than this share of the rate to send at was idle, so what it delivered says only that the link
  // carries at least that much: it may raise the rate, never lower it.
  private static let idle = 0.5
  // While frames wait for nothing, what is sent probes for more than was delivered, as BBR probes: faster by
  // `growingHeadroom` while each probe raises what is delivered, by `headroom` once one doesn't, for two spans and the
  // path's swing, so delivery shows it; again at once while delivery grows, else after `probeEvery`. Replayed against
  // modelled links: 1.25 from the start held a fast local network at QP 28 for its first second, where 1.5 is at QP 18
  // within half of one; a headroom held throughout kept a link without room full, its window holding frames back, at 46
  // frames a second and 28 ms more delay over Tailscale.
  private static let growingHeadroom = 1.5
  private static let headroom = 1.25
  private static let probeEvery: UInt64 = 2_000_000_000
  // A probe that raised what is delivered by this much found room.
  private static let grown = 1.1
  // Frames that wait longer than this beyond the path's own delay are in a queue of this Mac's, and what is sent goes a
  // little slower than what is delivered, so the queue drains, and the pacer's window shrinks to the least round trip.
  // Replayed: 10 ms left a modelled wired link whose rate fell tenfold 2.4 s behind at worst, against 0.8 s; 30 ms
  // let a probe over Tailscale hold frames back 100 ms, against 84 ms.
  private static let roomy: UInt64 = 20_000_000
  private static let drain = 0.9
  // A queue cuts only once frames have been late this long in a row: a radio that held frames lets them go together,
  // and they arrive within 4 ms (from a Mac on 2.4 GHz Wi-Fi), late all at once and then on time again.
  private static let lasting: UInt64 = 50_000_000
  // A frame that took this much longer than its bytes and the path need waited in a queue that grows: about twice the
  // jitter of an idle wired link.
  private static let queued: UInt64 = 40_000_000
  // A queue is the least delay over this many frames in a row, so one frame held up by jitter never cuts.
  private static let queueRun = 4
  // And over the path's own swing, up to this long: a radio that holds traffic for 80–110 ms at a time delays every
  // frame within a hold but the last. Longer holds, of 200–500 ms now and then on a Mac on 2.4 GHz Wi-Fi, end in a
  // clump that `lasting` tells apart: judging over that long would let a link that became slow build a queue as long.
  private static let longestHold: UInt64 = 250_000_000
  // The least path delay is forgotten after ten seconds, so a path that moves (relayed to direct) is followed.
  private static let pathMemory: UInt64 = 10_000_000_000
  // The path's swing is read from the last five seconds of probes, which it hears four times a second, as the round
  // trip's.
  private static let swingCount = 20
  // Late this long in a row is a slower path, not a queue.
  private static let lateFor: UInt64 = 1_000_000_000
  // A queue cuts the rate by a quarter, at most once in this long, roughly a round trip on a bad link.
  private static let cutEvery: UInt64 = 100_000_000
  private static let cut = 0.75
  private static let deliveredOver: UInt64 = 500_000_000
  private static let deliveredAtLeast = 4
  // Frames arriving at most this share of the rate they left at: the link is behind, not keeping up.
  private static let behind = 0.75
  // A cut rate recovers by this much each `cutEvery` without a queue, so a cut is undone within about a second.
  private static let recovery = 1.05
  // Only a frame whose bytes took at most this long on the wire, at the rate believed, may set the quickest path delay:
  // for a longer one, a rate believed too low would make its path look shorter than it is, and every frame after it
  // late, as on a long link after a cut.
  private static let sure: UInt64 = 10_000_000

  private struct Acknowledged {
    // Host time its acknowledgement arrived.
    let at: UInt64
    // Host time it left.
    let sentAt: UInt64
    // Viewer time it arrived.
    let received: UInt64
    let bytes: Int
  }

  private var samples: [(at: UInt64, bytesPerSecond: Int)] = []
  // What the link delivers at least, as a cut that forgot old samples left it, until samples timed since are `memory`
  // old.
  private var floor: (at: UInt64, bytesPerSecond: Int)?
  private var cap: Double?
  private var lastChange: UInt64 = 0
  // The first sample since which the link has delivered less than the least of `rates`, and whether it is sent at what
  // it delivers.
  private var lowSince: UInt64?
  private var low = false
  // When the link last pushed back: a queue or a full link cut the rate, or bytes arrived slower than they left.
  private var pushedAt: UInt64?
  // Frames the viewer acknowledged in the last two seconds, oldest first.
  private var acknowledged: [Acknowledged] = []
  // Side bytes that left in the last two seconds, by when, oldest first: they cross the link with the frames, so what
  // it delivered over a span counts them too, or a link carrying a file beside the picture would look slower than it
  // is.
  private var sides: [(at: UInt64, bytes: Int)] = []
  // The recent frames' one-way path delays, their delay less their own bytes' time on the wire, by when they left.
  private var recentPaths: [(sentAt: UInt64, path: UInt64)] = []
  private var quickest: (delay: UInt64, at: UInt64)?
  // The least a probe, or a frame sure of its path, took since `quickest` was set, which takes its place when it
  // expires.
  private var quickestMeanwhile: UInt64?
  private var lateSince: UInt64?
  // The last few seconds of probes' one-way delays, for how much the path swings by itself.
  private var probeDelays: [UInt64] = []
  // The probe under way: when it ends, and what was delivered as it began.
  private var probe: (until: UInt64, from: Int)?
  private var nextProbe: UInt64 = 0
  // Whether the last probe raised what is delivered.
  private var growing = true

  /// Whether the last frames waited for nothing of this Mac's beyond the path's own delay.
  private(set) var hasRoom = true

  /// Whether what is sent is probing for more than the link delivers.
  var isProbing: Bool {
    probe != nil
  }

  /// How many times a queue or a full link has cut the rate.
  private(set) var cuts = 0

  /// How many times a cut forgot what the link delivered more than `memory` ago.
  private(set) var forgotten = 0

  /// The rate the viewer received at, the highest of recent spans, once one has been timed.
  var delivered: Int? {
    guard let floor else {
      return sampled
    }
    return max(sampled ?? 0, floor.bytesPerSecond)
  }

  // The highest of the samples, without the floor a cut left. Without a copy of the samples: every frame's log notes
  // read it.
  private var sampled: Int? {
    samples.max { $0.bytesPerSecond < $1.bytesPerSecond }?.bytesPerSecond
  }

  /// The rate to send at, in bytes a second.
  var bytesPerSecond: Int {
    bounded(cap.map { min(aimed, $0) } ?? aimed)
  }

  /// The rate the link carries, in bytes a second: what it delivered, or less once a queue cut it, neither probing for
  /// more nor draining a queue.
  var carried: Int {
    let delivered = delivered.map(Double.init) ?? Double(Self.starting)
    return bounded(cap.map { min(delivered, $0) } ?? delivered)
  }

  // The least rate to send at: the least of `rates`, or what a link long slower than that delivers, which follows it
  // up at once.
  private var lowest: Int {
    guard low, let delivered else {
      return Self.rates.lowerBound
    }
    return min(max(delivered, Self.slowest), Self.rates.lowerBound)
  }

  private func bounded(_ rate: Double) -> Int {
    min(max(Int(rate), lowest), Self.rates.upperBound)
  }

  // What was delivered, faster or slower by whether frames wait; the starting rate before anything was.
  private var aimed: Double {
    guard let delivered else {
      return Double(Self.starting)
    }
    let gain = !hasRoom ? Self.drain : probe == nil ? 1 : growing ? Self.growingHeadroom : Self.headroom
    return Double(delivered) * gain
  }

  // How much the path's one-way delay swings by itself, as a radio holding traffic makes it: the fifth of the way down
  // from the top of the recent probes, over their least. One way, not the round trip, which swings with both ways'
  // holds, about twice as much: judging a queue over that long left a modelled Wi-Fi whose rate fell tenfold up to
  // 2.7 s behind over sixteen runs, against 2.3 s, and 0.18 s at the median one to three seconds on, against 0.12 s.
  private var swing: UInt64 {
    guard probeDelays.count >= Self.swingCount / 4, let first = probeDelays.first else {
      return 0
    }
    let sorted =
      probeDelays.map { Int64(bitPattern: $0 &- first) }
      .sorted()
    return UInt64(sorted[(sorted.count - 1) * 4 / 5] - sorted[0])
  }

  /// One frame the viewer received.
  ///
  /// - Parameters:
  ///   - frame: How it got there.
  ///   - at: Host time the acknowledgement arrived.
  mutating func add(_ frame: Delivery, at: UInt64) {
    let sentAt = at &- frame.trip
    acknowledged.append(Acknowledged(at: at, sentAt: sentAt, received: sentAt &+ frame.delay, bytes: frame.bytes))
    acknowledged.removeAll { $0.at + Self.memory < at }
    while samples.count > Self.kept, let first = samples.first, first.at + Self.memory < at {
      samples.removeFirst()
    }
    let spanned = deliverySample()
    if let spanned {
      samples.append((at, spanned.rate))
      if spanned.behind {
        pushedAt = at
      }
    }
    forgetFloor(at: at)
    let alone = timedAlone(frame)
      .flatMap(counted)
    if let alone {
      samples.append((at, alone))
      forgetFloor(at: at)
      // A frame that left at once and took its time arriving is a link behind.
      if alone < Self.rates.lowerBound {
        pushedAt = at
      }
    }
    lowered(timed: spanned != nil || alone != nil, at: at)
    // The frame's one-way delay beyond its own bytes at the rate believed: what the path and any queue took.
    let wire = UInt64(Double(frame.bytes) / Double(bytesPerSecond) * 1_000_000_000)
    let path = frame.delay &- wire
    recentPaths.append((sentAt, path))
    let hold = min(swing, Self.longestHold)
    while recentPaths.count > Self.queueRun, let first = recentPaths.first, first.sentAt &+ hold < sentAt {
      recentPaths.removeFirst()
    }
    let late = quickest.map { Int64(bitPattern: path &- $0.delay) > Int64(hold + Self.roomy) } ?? false
    // A frame that sets a new quickest path is no queue: the rate goes on recovering, or a rate cut while frames are
    // small, each of which sets it, would never come back.
    let over = overQuickest(path, sure: wire <= Self.sure, alone: frame.ahead == 0, at: at)
    hasRoom = over ?? 0 <= Int64(Self.roomy)
    probeNext(for: 2 * Self.span + hold, at: at, late: late)
    // Only a frame that left behind others can show a queue of ours: one alone that came late met the path's own delay,
    // as a Wi-Fi spike on an idle link, which no cut would help, and cutting there leaves the rate at the floor.
    if let over, recentPaths.count >= Self.queueRun, over > Int64(Self.queued), frame.ahead > 0,
      let since = lateSince, at >= since + Self.lasting
    {
      queue(at: at)
    } else {
      recover(at: at)
    }
  }

  /// Side bytes left on the link beside the frames: they count in what it delivers between the frames around them.
  ///
  /// - Parameters:
  ///   - bytes: How many.
  ///   - at: When they left, in host time.
  mutating func sideSent(_ bytes: Int, at: UInt64) {
    sides.append((at, bytes))
    sides.removeAll { $0.at + Self.memory < at }
  }

  /// One of this Mac's clock probes reached the viewer. It carries no bytes to speak of, so its one-way delay is the
  /// path's own with any queue, and the least of them the path's own: what frames are judged against, even while every
  /// frame of a scroll is too large to be sure of its own.
  ///
  /// - Parameters:
  ///   - oneWay: From when it left, on this Mac's clock, to when it arrived, on the viewer's.
  ///   - at: When it came back, in host time.
  mutating func probed(oneWay: UInt64, at: UInt64) {
    probeDelays.append(oneWay)
    if probeDelays.count > Self.swingCount {
      probeDelays.removeFirst()
    }
    _ = heard(oneWay, at: at)
  }

  // A one-way delay of the path's own, from a probe or a frame sure of its path: one quicker than the least known takes
  // its place at once; once that is ten seconds old, the least heard since does, never the latest, which a radio's hold
  // or a queue may have delayed. Returns whether the least changed.
  private mutating func heard(_ delay: UInt64, at: UInt64) -> Bool {
    guard let known = quickest, Int64(bitPattern: delay &- known.delay) > 0 else {
      quickest = (delay, at)
      quickestMeanwhile = nil
      lateSince = nil
      return true
    }
    let meanwhile = quickestMeanwhile.map { Int64(bitPattern: delay &- $0) < 0 ? delay : $0 } ?? delay
    guard known.at + Self.pathMemory < at else {
      quickestMeanwhile = meanwhile
      return false
    }
    quickest = (meanwhile, at)
    quickestMeanwhile = nil
    lateSince = nil
    return true
  }

  // Ends a probe that has run its time, and starts the next when it is due, frames wait for nothing and this one came
  // within the path's swing: one later may be the first of a queue the frames before it don't show yet, as a link whose
  // rate just fell makes (a modelled wired link falling tenfold had a probe start on its first late frame, and queued
  // frames 0.8 s, against 0.7 s).
  private mutating func probeNext(for time: UInt64, at: UInt64, late: Bool) {
    if let probe, at >= probe.until {
      growing = Double(delivered ?? 0) >= Double(probe.from) * Self.grown
      nextProbe = growing ? at : at + Self.probeEvery
      self.probe = nil
    }
    if probe == nil, hasRoom, !late, at >= nextProbe, let delivered {
      probe = (at + time, delivered)
    }
  }

  // Bytes the viewer received since the latest earlier frame that arrived at least `span` before this one, over that
  // time or the time they took to leave, whichever is longer: frames a radio held and let go together arrive in a
  // moment, but left over the whole hold. Nil until a span has passed, and for a span sent too slowly to say more than
  // that the link carries what little was sent. Whether they arrived at most `behind` of the rate they left at: the
  // link behind, rather than carrying what was sent.
  private func deliverySample() -> (rate: Int, behind: Bool)? {
    guard let latest = acknowledged.last else {
      return nil
    }
    var bytes = 0
    for index in stride(from: acknowledged.count - 2, through: 0, by: -1) {
      let earlier = acknowledged[index]
      bytes += acknowledged[index + 1].bytes
      let received = Int64(bitPattern: latest.received &- earlier.received)
      guard received >= Int64(Self.span) else {
        continue
      }
      // Side bytes that left between the two frames went ahead of the later one, so they had arrived when it did.
      bytes += sides.reduce(0) { $0 + ($1.at > earlier.sentAt && $1.at <= latest.sentAt ? $1.bytes : 0) }
      let left = latest.sentAt > earlier.sentAt ? latest.sentAt - earlier.sentAt : 0
      let rate = Int(Double(bytes) * 1_000_000_000 / Double(max(UInt64(received), left)))
      let sending = Double(bytes) * 1_000_000_000 / Double(max(left, 1))
      guard sending >= Double(bytesPerSecond) * Self.idle || rate > delivered ?? Self.starting else {
        return nil
      }
      return (rate, Double(rate) <= sending * Self.behind)
    }
    return nil
  }

  // The cut's floor goes once it is `memory` old and a sample was timed since.
  private mutating func forgetFloor(at: UInt64) {
    if let floor, floor.at + Self.memory < at, samples.contains(where: { $0.at > floor.at }) {
      self.floor = nil
    }
  }

  // Whether the link is sent at what it delivers: once a sample `lowFor` after the first under the least of `rates`
  // leaves the samples still under it, whatever floor a cut left, and the link pushed back no more than `lowFor` before
  // that first; no longer once it delivers that much. A cut rate never stays below the least rate to send at, so
  // recovery starts there.
  private mutating func lowered(timed: Bool, at: UInt64) {
    if let sampled, sampled < Self.rates.lowerBound {
      if timed, !low {
        let since = lowSince ?? at
        lowSince = since
        low = at >= since + Self.lowFor && pushedAt.map { $0 + Self.lowFor >= since } == true
        // What a cut left the link believed to deliver at least was the least rate to send at, not what it delivered.
        if low, let floor {
          self.floor = (floor.at, min(floor.bytesPerSecond, sampled))
        }
      }
    } else {
      lowSince = nil
      low = false
    }
    if let cap, cap < Double(lowest) {
      self.cap = Double(lowest)
    }
  }

  // A large frame's own timing, when it counts: the first of a link untimed so far that is under the least of `rates`,
  // and one more of a link that delivers less, which raises what it delivers only once it is sent at that.
  private func counted(_ alone: Int) -> Int? {
    guard let delivered else {
      return alone < Self.rates.lowerBound ? alone : nil
    }
    return delivered < Self.rates.lowerBound && (low || alone <= delivered) ? alone : nil
  }

  // A large frame's bytes over its delay beyond the path's least, nil for a small one or before the path is known.
  private func timedAlone(_ frame: Delivery) -> Int? {
    guard frame.bytes >= Self.timedAlone, let quickest else {
      return nil
    }
    // The least of the probes too: a path judged slower after a second of late frames may have kept some of their wire
    // time, as a rate believed too high takes too little off.
    let path = probeDelays.reduce(quickest.delay) { Int64(bitPattern: $1 &- $0) < 0 ? $1 : $0 }
    let beyond = Int64(bitPattern: frame.delay &- path)
    guard beyond > 0 else {
      return nil
    }
    return Int(Double(frame.bytes) * 1_000_000_000 / Double(beyond))
  }

  // How far the least of the recent path delays is over the quickest one, kept ten seconds; nil when this frame, `sure`
  // of its path, renewed the quickest. Delays are compared by their signed difference,
  // which stays right across a wrap. Frames late for over a second in a row aren't a queue the pacer would let last,
  // once one that left with nothing ahead of it is late too: the path became slower, or the viewer's clock jumped as
  // its Mac slept, and the least of them becomes the quickest.
  private mutating func overQuickest(_ path: UInt64, sure: Bool, alone: Bool, at: UInt64) -> Int64? {
    if sure, heard(path, at: at) {
      return nil
    }
    guard let known = quickest else {
      lateSince = nil
      return nil
    }
    let under = Int64(bitPattern: path &- known.delay)
    if under <= 0 {
      lateSince = nil
      return under
    }
    let least =
      recentPaths.map(\.path)
      .min { Int64(bitPattern: $0 &- $1) < 0 } ?? path
    let over = Int64(bitPattern: least &- known.delay)
    guard over > Int64(Self.queued) else {
      lateSince = nil
      return over
    }
    guard let since = lateSince else {
      lateSince = at
      return over
    }
    guard at >= since + Self.lateFor, alone else {
      return over
    }
    quickest = (least, at)
    quickestMeanwhile = nil
    lateSince = nil
    cap = nil
    return nil
  }

  /// Whether the link took a frame only after a wait long enough that its own queue was full.
  ///
  /// - Parameter waited: How long handing the frame over took, in nanoseconds.
  /// - Returns: Whether the link's queue was full.
  static func isBlocked(waited: UInt64) -> Bool {
    waited >= blockedAfter
  }

  /// The link took a frame only after a wait: bytes go in faster than they leave, and its own queue is full. Cut by a
  /// quarter at once, without waiting for the frames behind it to come back late. Only by a quarter: a wait says the
  /// rate is too high, not what the link gives, and what was delivered meanwhile is the stall's, near nothing (a
  /// 0.5 s wait cut a Mac on 2.4 GHz Wi-Fi from 3 MB/s to 250 KB/s, and the picture went blurry for six seconds).
  ///
  /// - Parameter at: When, in host time.
  mutating func blocked(at: UInt64) {
    queue(at: at, toArriving: false)
  }

  // A queue cuts by a quarter, or straight to what the viewer is receiving when the link is behind: frames arriving
  // slower than they left show the link's real rate, so a link whose rate fell, as Wi-Fi's does, is followed at once
  // rather than over a second of cuts that let a queue seconds long build. A link that keeps up delivers only what was
  // sent, which says nothing of what it could carry, so then the cut is a quarter.
  private mutating func queue(at: UInt64, toArriving: Bool = true) {
    guard at >= lastChange + Self.cutEvery else {
      return
    }
    lastChange = at
    pushedAt = at
    cuts += 1
    // A probe found the link full: it ends, and the next waits, so the cut is from what is delivered, not above it.
    probe = nil
    growing = false
    nextProbe = at + Self.probeEvery
    let cut = Double(bytesPerSecond) * Self.cut
    let arriving = toArriving ? arriving(at: at) : nil
    // Never below the floor, so recovery starts from what the link is believed to give at least.
    let capped = max(Double(lowest), min(cut, arriving ?? cut))
    cap = capped
    // Each further cut says the link carries less again: what it delivers at least goes down with it.
    if let floor {
      self.floor = (floor.at, min(floor.bytesPerSecond, Int(capped)))
    }
    forgetPeaks(at: at, cut: capped)
  }

  // A queue shows the link no longer carries what it did: samples older than `memory`, kept only so a quiet spell
  // wouldn't forget them, go, so recovery climbs back to what the link delivers now and not to a peak of another
  // route. The cut rate stands for what it delivers at least until samples timed since say otherwise, as a cut is
  // only by a quarter: a recent sample timed across the stall itself, 200 KB/s where 3 MB/s was learned, would
  // otherwise be all that is left.
  private mutating func forgetPeaks(at: UInt64, cut: Double) {
    let before = samples.count
    samples.removeAll { $0.at + Self.memory < at }
    guard samples.count < before else {
      return
    }
    forgotten += 1
    floor = (at, Int(cut))
  }

  // Bytes a second the viewer received over the last half second, when the link is behind: they arrived at most
  // `behind` of the rate they left at. Nil when it keeps up, or there are too few to say.
  private func arriving(at: UInt64) -> Double? {
    let recent = acknowledged.filter { $0.at + Self.deliveredOver >= at }
    guard recent.count >= Self.deliveredAtLeast, let first = recent.first, let last = recent.last, last.at > first.at,
      last.sentAt > first.sentAt
    else {
      return nil
    }
    let bytes = Double(
      recent.dropFirst()
        .reduce(0) { $0 + $1.bytes }
    )
    let arriving = bytes * 1_000_000_000 / Double(last.at - first.at)
    let leaving = bytes * 1_000_000_000 / Double(last.sentAt - first.sentAt)
    return arriving <= leaving * Self.behind ? arriving : nil
  }

  private mutating func recover(at: UInt64) {
    guard let cap, at >= lastChange + Self.cutEvery else {
      return
    }
    let steps = Double(at - lastChange) / Double(Self.cutEvery)
    let raised = cap * pow(Self.recovery, steps)
    lastChange = at
    self.cap = raised >= aimed ? nil : raised
  }
}
