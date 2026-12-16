import Testing

@testable import EchoHost

struct LinkEstimateTests {
  private static let millisecond: UInt64 = 1_000_000
  // The path's own one-way delay, as the probes find it.
  private static let path = 10 * millisecond

  private static func frame(_ bytes: Int, delay: UInt64, trip: UInt64 = 0, ahead: Int = 0) -> Delivery {
    Delivery(bytes: bytes, ahead: ahead, trip: trip, delay: delay)
  }

  // Frames of 30 KB leaving every 10 ms from `from` until `until` and arriving on the path's own delay: 3 MB/s.
  private static func steady(_ link: inout LinkEstimate, from: UInt64, until: UInt64) {
    for sent in stride(from: from, to: until, by: Int(10 * millisecond)) {
      link.add(frame(30_000, delay: path, trip: 2 * path, ahead: 30_000), at: sent + 2 * path)
    }
  }

  @Test("before anything is timed the link is assumed slow; then it is what the viewer received over at least 150 ms")
  func learns() {
    var link = LinkEstimate()
    #expect(link.bytesPerSecond == LinkEstimate.starting)
    #expect(link.delivered == nil)
    Self.steady(&link, from: 0, until: 160 * Self.millisecond)
    #expect(link.delivered == 3_000_000)
  }

  @Test("frames a radio held and let go together are timed over the time they took to leave, not by their trip")
  func radioHolds() {
    // 20 KB every 16 ms, 1.25 MB/s, through a radio that lets traffic go every 100 ms: each frame's trip is mostly the
    // wait, so timed alone it would say 200 KB/s.
    var link = LinkEstimate()
    for index: UInt64 in 0..<40 {
      let sent = index * 16 * Self.millisecond
      let release = (sent / (100 * Self.millisecond) + 1) * 100 * Self.millisecond
      let delay = release - sent
      let back = 5 * Self.millisecond
      link.add(Self.frame(20_000, delay: delay, trip: delay + back), at: release + back)
    }
    let sent = 1_100_000...1_300_000
    #expect(link.delivered.map { sent.contains($0) } == true)
  }

  @Test("side bytes that left between two frames count in what the link delivered")
  func sideBytes() {
    // 15 KB frames every 10 ms, and as many side bytes beside each: 3 MB/s delivered, not the frames' 1.5 MB/s.
    var link = LinkEstimate()
    for sent in stride(from: 0, to: 160 * Self.millisecond, by: Int(10 * Self.millisecond)) {
      link.sideSent(15_000, at: sent + 5 * Self.millisecond)
      link.add(Self.frame(15_000, delay: Self.path, trip: 2 * Self.path, ahead: 15_000), at: sent + 2 * Self.path)
    }
    #expect(link.delivered == 3_000_000)
  }

  @Test("a span sent at under half the rate says only that the link carries that much: it never lowers what is known")
  func idleNeverLowers() {
    var link = LinkEstimate()
    #expect(link.bytesPerSecond == LinkEstimate.starting)
    for step: UInt64 in 0..<40 {
      link.add(Self.frame(1_000, delay: Self.path), at: step * 100 * Self.millisecond)
    }
    #expect(link.delivered == nil)
    Self.steady(&link, from: 4_000 * Self.millisecond, until: 4_160 * Self.millisecond)
    for step: UInt64 in 0..<30 {
      link.add(Self.frame(1_000, delay: Self.path), at: (4_200 + step * 100) * Self.millisecond)
    }
    #expect(link.delivered == 3_000_000)
  }

  @Test(
    "while frames wait for nothing, what is sent probes for more: by half while that grows, a quarter once it doesn't"
  )
  func probes() {
    var link = LinkEstimate()
    Self.steady(&link, from: 0, until: 160 * Self.millisecond)
    #expect(link.bytesPerSecond == 4_500_000)
    // Two spans later the probe ends, having found nothing more: what is sent is what is delivered.
    Self.steady(&link, from: 160 * Self.millisecond, until: 500 * Self.millisecond)
    #expect(link.bytesPerSecond == 3_000_000)
    // Two seconds after that, the next probe, a quarter above.
    Self.steady(&link, from: 500 * Self.millisecond, until: 2_500 * Self.millisecond)
    #expect(link.bytesPerSecond == 3_750_000)
  }

  @Test("what the link carries is what it delivered, neither probing nor draining; a cut ends a probe and goes below")
  func carried() {
    var link = LinkEstimate()
    #expect(link.carried == LinkEstimate.starting)
    Self.steady(&link, from: 0, until: 160 * Self.millisecond)
    #expect(link.bytesPerSecond == 4_500_000)
    #expect(link.carried == 3_000_000)
    link.blocked(at: 200 * Self.millisecond)
    #expect(link.carried == 2_250_000)
    #expect(link.bytesPerSecond == 2_250_000)
  }

  @Test("frames that wait beyond the path's least, from the probes, send a tenth below what is delivered, so it drains")
  func drains() {
    var link = LinkEstimate()
    link.probed(oneWay: Self.path, at: 0)
    Self.steady(&link, from: 0, until: 500 * Self.millisecond)
    #expect(link.hasRoom)
    for step: UInt64 in 0..<4 {
      let at = (520 + step * 10) * Self.millisecond
      link.add(Self.frame(30_000, delay: 4 * Self.path, ahead: 30_000), at: at)
    }
    #expect(!link.hasRoom)
    #expect(link.bytesPerSecond == 2_700_000)
  }

  @Test("frames over 40 ms late for 50 ms in a row behind others cut the rate once a round trip, never below the floor")
  func queueCuts() {
    var link = LinkEstimate()
    link.probed(oneWay: Self.path, at: 0)
    for step: UInt64 in 1...4 {
      link.add(Self.frame(1_000, delay: 8 * Self.path, ahead: 500), at: step * 100 * Self.millisecond)
    }
    #expect(link.bytesPerSecond == LinkEstimate.starting * 3 / 4)
    #expect(link.cuts == 1)
    for step: UInt64 in 5...12 {
      link.add(Self.frame(1_000, delay: 8 * Self.path, ahead: 500), at: step * 100 * Self.millisecond)
    }
    #expect(link.bytesPerSecond == LinkEstimate.rates.lowerBound)
  }

  @Test("frames a radio held and let go come late all at once, then on time, and cut nothing")
  func clumpCutsNothing() {
    var link = LinkEstimate()
    link.probed(oneWay: Self.path, at: 0)
    for step: UInt64 in 0..<6 {
      let late = Self.frame(1_000, delay: (30 - step * 2) * Self.path, ahead: 5_000)
      link.add(late, at: 300 * Self.millisecond + step * 100_000)
    }
    for step: UInt64 in 0..<6 {
      let onTime = Self.frame(1_000, delay: Self.path, ahead: 5_000)
      link.add(onTime, at: (310 + step * 16) * Self.millisecond)
    }
    #expect(link.cuts == 0)
  }

  // Probes whose one-way delays swing by `by` over the path's own, as a radio holding traffic makes them: one in five
  // crosses on the path's least.
  private static func swinging(_ link: inout LinkEstimate, by: UInt64) {
    for index: UInt64 in 0..<20 {
      link.probed(oneWay: path + (index % 5 == 0 ? 0 : by), at: index * 250 * millisecond)
    }
  }

  @Test("lateness within the path's swing, the least over a hold, is never taken for a queue")
  func holdIsNotQueue() {
    var link = LinkEstimate()
    Self.swinging(&link, by: 120 * Self.millisecond)
    // Frames every 16 ms; a radio holds them for up to 100 ms, so only one in six crosses on the path's own delay.
    for index: UInt64 in 0..<120 {
      let sent = 5_000 * Self.millisecond + index * 16 * Self.millisecond
      let delay = index % 6 == 5 ? Self.path : (10 - index % 6) * Self.path
      link.add(Self.frame(1_000, delay: delay, ahead: 5_000), at: sent + delay)
    }
    #expect(link.cuts == 0)
  }

  @Test("the swing a queue is judged over is the probes' one way: within it a hold leaves room, beyond it frames wait")
  func swingFromProbes() {
    // Frames on time every 16 ms, then four held 60 ms, as a radio holds what crosses it.
    func hasRoom(swing: UInt64) -> Bool {
      var link = LinkEstimate()
      Self.swinging(&link, by: swing)
      for index: UInt64 in 0..<16 {
        let sent = 5_000 * Self.millisecond + index * 16 * Self.millisecond
        let delay = index < 12 ? Self.path : Self.path + 60 * Self.millisecond
        link.add(Self.frame(1_000, delay: delay, trip: delay, ahead: 5_000), at: sent + delay)
      }
      return link.hasRoom
    }
    #expect(hasRoom(swing: 100 * Self.millisecond))
    #expect(!hasRoom(swing: 0))
  }

  @Test("one frame held up by jitter among quick ones cuts nothing")
  func jitter() {
    var link = LinkEstimate()
    link.probed(oneWay: Self.path, at: 0)
    for step: UInt64 in 0..<40 {
      let delay = (step % 3 == 0 ? 12 : 1) * Self.path
      link.add(Self.frame(1_000, delay: delay, ahead: 500), at: step * 50 * Self.millisecond)
    }
    #expect(link.cuts == 0)
  }

  @Test("delays that wrap around zero across the two clocks are judged by their difference")
  func wrapped() {
    let below = UInt64.max - 20 * Self.millisecond
    var steady = LinkEstimate()
    steady.probed(oneWay: below, at: 0)
    for step: UInt64 in 0..<20 {
      steady.add(Self.frame(1_000, delay: below &+ step % 2 * Self.millisecond, ahead: 500), at: step)
    }
    #expect(steady.cuts == 0)
    var queued = LinkEstimate()
    queued.probed(oneWay: below, at: 0)
    for step: UInt64 in 1...6 {
      let late = Self.frame(1_000, delay: below &+ 70 * Self.millisecond, ahead: 500)
      queued.add(late, at: step * 100 * Self.millisecond)
    }
    #expect(queued.cuts > 0)
  }

  @Test("frames late for over a second are a slower path once one that left alone is late too: the rate comes back")
  func newPath() {
    var link = LinkEstimate()
    link.probed(oneWay: Self.path, at: 0)
    for step: UInt64 in 1...15 {
      link.add(Self.frame(1_000, delay: 12 * Self.path, ahead: 500), at: step * 100 * Self.millisecond)
    }
    #expect(link.bytesPerSecond < LinkEstimate.starting)
    link.add(Self.frame(1_000, delay: 12 * Self.path), at: 1_600 * Self.millisecond)
    #expect(link.bytesPerSecond == LinkEstimate.starting)
  }

  @Test("frames late for over a second that all left behind others are a queue that stands, never a slower path")
  func standingQueue() {
    var link = LinkEstimate()
    link.probed(oneWay: Self.path, at: 0)
    for step: UInt64 in 1...30 {
      link.add(Self.frame(1_000, delay: 12 * Self.path, ahead: 500), at: step * 100 * Self.millisecond)
    }
    #expect(link.bytesPerSecond == LinkEstimate.rates.lowerBound)
  }

  @Test("once frames stop waiting, a cut rate comes back, by a twentieth every tenth of a second")
  func recovers() {
    var link = LinkEstimate()
    link.probed(oneWay: Self.path, at: 0)
    for step: UInt64 in 1...4 {
      link.add(Self.frame(1_000, delay: 8 * Self.path, ahead: 500), at: step * 100 * Self.millisecond)
    }
    #expect(link.bytesPerSecond == LinkEstimate.starting * 3 / 4)
    for step: UInt64 in 5...7 {
      link.add(Self.frame(1_000, delay: Self.path), at: step * 100 * Self.millisecond)
    }
    #expect(link.bytesPerSecond < LinkEstimate.starting)
    for step: UInt64 in 8...10 {
      link.add(Self.frame(1_000, delay: Self.path), at: step * 100 * Self.millisecond)
    }
    #expect(link.bytesPerSecond == LinkEstimate.starting)
  }

  @Test("the path's least is the probes': without it large frames can't be judged, with it their queue cuts")
  func probesGiveThePath() {
    // 30 KB frames at 800 KB/s take 37 ms on the wire: too long to be sure of their own path.
    var unknown = LinkEstimate()
    var known = LinkEstimate()
    known.probed(oneWay: Self.path, at: 0)
    for step: UInt64 in 1...6 {
      let late = Self.frame(30_000, delay: 15 * Self.path, ahead: 30_000)
      unknown.add(late, at: step * 100 * Self.millisecond)
      known.add(late, at: step * 100 * Self.millisecond)
    }
    #expect(unknown.cuts == 0)
    #expect(known.cuts > 0)
  }

  @Test("a probe starts only on a frame that came on time: one late may be the first of a queue the rest don't show")
  func probeWaitsForOnTime() {
    var link = LinkEstimate()
    link.probed(oneWay: Self.path, at: 0)
    // The first probe ends at 470 ms having found nothing more, so the next is due at 2.47 s.
    Self.steady(&link, from: 0, until: 2_400 * Self.millisecond)
    #expect(link.bytesPerSecond == 3_000_000)
    let late = Self.frame(30_000, delay: 11 * Self.path, trip: 12 * Self.path, ahead: 30_000)
    link.add(late, at: 2_570 * Self.millisecond)
    #expect(link.bytesPerSecond == 3_000_000)
    Self.steady(&link, from: 2_560 * Self.millisecond, until: 2_570 * Self.millisecond)
    #expect(link.bytesPerSecond == 3_750_000)
  }

  @Test("the least probe is forgotten after ten seconds, and the least since takes its place, not the latest")
  func pathRenewed() {
    var link = LinkEstimate()
    link.probed(oneWay: Self.path, at: 0)
    link.probed(oneWay: 3 * Self.path, at: 1_000 * Self.millisecond)
    link.probed(oneWay: 5 * Self.path, at: 10_500 * Self.millisecond)
    // 75 ms late against the 30 ms probe is a queue; against the 50 ms one it wouldn't be.
    for step: UInt64 in 1...6 {
      let late = Self.frame(1_000, delay: 75 * Self.millisecond, ahead: 500)
      link.add(late, at: (10_500 + step * 100) * Self.millisecond)
    }
    #expect(link.cuts > 0)
  }

  @Test("a frame sure of its path renews the least as a probe does: with the least since, not its own")
  func frameRenewsPath() {
    var link = LinkEstimate()
    link.probed(oneWay: Self.path, at: 0)
    link.probed(oneWay: 3 * Self.path, at: 1_000 * Self.millisecond)
    // Ten seconds on, a small frame a radio held 60 ms: the least since, 30 ms, takes the place of the 10 ms, not it.
    link.add(Self.frame(1_000, delay: 6 * Self.path), at: 10_500 * Self.millisecond)
    for step: UInt64 in 1...6 {
      let late = Self.frame(1_000, delay: 75 * Self.millisecond, ahead: 500)
      link.add(late, at: (10_500 + step * 100) * Self.millisecond)
    }
    #expect(link.cuts > 0)
  }

  @Test("a long frame, timed at a rate believed too low, never sets the path delay the rest are judged against")
  func longFrameNotQuickest() {
    var link = LinkEstimate()
    link.probed(oneWay: Self.path, at: 0)
    // A 300 KB frame at 800 KB/s would take 375 ms, so its path reads far too short, and is ignored.
    link.add(Self.frame(300_000, delay: 4 * Self.path), at: 100 * Self.millisecond)
    for step: UInt64 in 2...6 {
      link.add(Self.frame(1_000, delay: 12 * Self.millisecond, ahead: 500), at: step * 100 * Self.millisecond)
    }
    #expect(link.cuts == 0)
  }

  @Test("a late frame that left alone, as on an idle link in a Wi-Fi spike, cuts nothing")
  func lateAloneCutsNothing() {
    var link = LinkEstimate()
    link.probed(oneWay: Self.path, at: 0)
    for step: UInt64 in 1...8 {
      link.add(Self.frame(1_000, delay: 20 * Self.path), at: step * 100 * Self.millisecond)
    }
    #expect(link.cuts == 0)
  }

  @Test(
    "a queue cuts the rate straight to what the viewer receives when the link is behind; when it keeps up, a quarter"
  )
  func cutToArriving() {
    // Both learn 3 MB/s, which they remember two seconds. Then frames of 40 KB leave every 50 ms and arrive every
    // 100 ms, later and later: 400 KB/s getting through, half what is sent.
    var behind = LinkEstimate()
    behind.probed(oneWay: Self.path, at: 0)
    Self.steady(&behind, from: 0, until: 500 * Self.millisecond)
    for step: UInt64 in 1...6 {
      let sent = (500 + step * 50) * Self.millisecond
      let delay = (250 + step * 50) * Self.millisecond
      let back = 10 * Self.millisecond
      let frame = Self.frame(40_000, delay: delay, trip: delay + back, ahead: 40_000)
      behind.add(frame, at: sent + delay + back)
    }
    #expect(behind.bytesPerSecond <= 400_000)
    // The same frames late by as much but arriving as fast as they left: the link keeps up, and the cut is a quarter.
    var keepsUp = LinkEstimate()
    keepsUp.probed(oneWay: Self.path, at: 0)
    Self.steady(&keepsUp, from: 0, until: 500 * Self.millisecond)
    for step: UInt64 in 1...6 {
      let sent = (500 + step * 100) * Self.millisecond
      let delay = 300 * Self.millisecond
      let back = 10 * Self.millisecond
      let frame = Self.frame(40_000, delay: delay, trip: delay + back, ahead: 40_000)
      keepsUp.add(frame, at: sent + delay + back)
    }
    #expect(keepsUp.bytesPerSecond > 1_000_000)
  }

  @Test("a frame the link took within 20 ms found room; one that waited longer found its queue full")
  func blockedAfter() {
    #expect(!LinkEstimate.isBlocked(waited: 19 * Self.millisecond))
    #expect(LinkEstimate.isBlocked(waited: 20 * Self.millisecond))
  }

  @Test("a frame the link took only after a wait cuts the rate at once, and again only after a round trip")
  func blockedCuts() {
    var link = LinkEstimate()
    link.blocked(at: 200 * Self.millisecond)
    let cut = link.bytesPerSecond
    #expect(cut == LinkEstimate.starting * 3 / 4)
    link.blocked(at: 250 * Self.millisecond)
    #expect(link.bytesPerSecond == cut)
    link.blocked(at: 300 * Self.millisecond)
    #expect(link.bytesPerSecond < cut)
  }

  @Test("a wait cuts by a quarter only, even when little was delivered while the link stalled")
  func blockedNotToStall() {
    var link = LinkEstimate()
    // Four frames left 10 ms apart and were acknowledged 100 ms apart: what arrived is far below what left.
    for step: UInt64 in 0..<4 {
      let frame = Self.frame(1_000, delay: Self.path, trip: (step * 90 + 400) * Self.millisecond)
      link.add(frame, at: (step * 100 + 500) * Self.millisecond)
    }
    let before = link.bytesPerSecond
    link.blocked(at: 900 * Self.millisecond)
    #expect(link.bytesPerSecond == before * 3 / 4)
  }

  @Test("a queue after a quiet spell forgets what the link delivered before it, so the rate climbs back only to now's")
  func forgetsOldPeak() {
    var link = LinkEstimate()
    let ms = Self.millisecond
    link.probed(oneWay: Self.path, at: 0)
    Self.steady(&link, from: 0, until: 500 * ms)
    #expect(link.delivered == 3_000_000)
    // Five seconds of quiet, then frames late behind others: the route is slower now.
    let quiet = 5_500 * ms
    for step: UInt64 in 0..<8 {
      link.add(Self.frame(1_000, delay: 8 * Self.path, ahead: 500), at: quiet + step * 100 * ms)
    }
    #expect(link.cuts > 1)
    #expect(link.forgotten == 1)
    // Each cut since the first lowered what it delivers at least with it.
    let after = link.delivered
    #expect(after.map { $0 < 2_025_000 } == true)
    for step: UInt64 in 8..<40 {
      link.add(Self.frame(1_000, delay: Self.path), at: quiet + step * 100 * ms)
    }
    #expect(link.carried == after)
  }

  @Test("a queue while the link is busy forgets nothing, as what it delivered is recent")
  func busyForgetsNothing() {
    var link = LinkEstimate()
    let ms = Self.millisecond
    link.probed(oneWay: Self.path, at: 0)
    Self.steady(&link, from: 0, until: 500 * ms)
    for step: UInt64 in 0..<8 {
      link.add(Self.frame(1_000, delay: 8 * Self.path, ahead: 500), at: 600 * ms + step * 100 * ms)
    }
    #expect(link.cuts > 0)
    #expect(link.forgotten == 0)
    #expect(link.delivered == 3_000_000)
  }

  @Test("a cut after a quiet spell keeps at least the cut rate, though the one span timed since crossed the stall")
  func forgetsNotBelowTheCut() {
    var link = LinkEstimate()
    let ms = Self.millisecond
    link.probed(oneWay: Self.path, at: 0)
    Self.steady(&link, from: 0, until: 500 * ms)
    let quiet = 5_500 * ms
    // Two frames leave 17 ms apart and arrive 200 ms apart: 40 KB over the stall, 200 KB/s.
    link.add(Self.frame(1_000, delay: Self.path, trip: 2 * Self.path), at: quiet + 2 * Self.path)
    link.add(Self.frame(40_000, delay: 193 * ms, trip: 203 * ms, ahead: 40_000), at: quiet + 220 * ms)
    #expect(link.delivered == 3_000_000)
    link.blocked(at: quiet + 221 * ms)
    #expect(link.forgotten == 1)
    #expect(link.delivered == 2_250_000)
  }

  // Frames of `bytes` leaving every `every` from `from` until `until` and arriving on the path's own delay.
  private static func paced(
    _ link: inout LinkEstimate,
    _ bytes: Int,
    every: UInt64,
    from: UInt64,
    until: UInt64
  ) {
    for sent in stride(from: from, to: until, by: Int(every)) {
      link.add(frame(bytes, delay: path, trip: 2 * path), at: sent + 2 * path)
    }
  }

  @Test(
    "a slow link that pushed back is sent at what it delivers two seconds on, cut no lower, and from 200 KB/s up once faster"
  )
  func slowLinkFloor() {
    var link = LinkEstimate()
    let ms = Self.millisecond
    let start = 1_000 * ms
    link.probed(oneWay: Self.path, at: 0)
    // 60 KB, 600 ms beyond the path's least: 100 KB/s, the first the link is timed at; then it takes a frame only after
    // a wait.
    link.add(Self.frame(60_000, delay: Self.path + 600 * ms, trip: 2 * Self.path + 600 * ms), at: start)
    #expect(link.delivered == 100_000)
    link.blocked(at: start + 10 * ms)
    // 12 KB every 100 ms: 120 KB/s.
    Self.paced(&link, 12_000, every: 100 * ms, from: start + 100 * ms, until: start + 1_900 * ms)
    #expect(link.delivered == 120_000)
    #expect(link.bytesPerSecond == LinkEstimate.rates.lowerBound)
    Self.paced(&link, 12_000, every: 100 * ms, from: start + 1_900 * ms, until: start + 2_500 * ms)
    #expect(link.carried == 120_000)
    #expect(link.bytesPerSecond < LinkEstimate.rates.lowerBound)
    link.blocked(at: start + 2_500 * ms)
    #expect(link.bytesPerSecond == 120_000)
    // 40 KB every 100 ms: 400 KB/s, from 200 KB/s up, not from the cut rate.
    Self.paced(&link, 40_000, every: 100 * ms, from: start + 2_600 * ms, until: start + 3_000 * ms)
    #expect(link.delivered == 400_000)
    #expect(link.bytesPerSecond > LinkEstimate.rates.lowerBound)
  }

  @Test("a link sent at what it delivers goes no lower than 30 KB/s, and a large frame timed alone lifts it at once")
  func slowestRate() {
    var link = LinkEstimate()
    let ms = Self.millisecond
    let start = 1_000 * ms
    link.probed(oneWay: Self.path, at: 0)
    // 50 KB, 5 s beyond the path's least: 10 KB/s.
    link.add(Self.frame(50_000, delay: Self.path + 5_000 * ms, trip: 2 * Self.path + 5_000 * ms), at: start)
    link.blocked(at: start + 10 * ms)
    let later = start + 2_100 * ms
    link.add(Self.frame(50_000, delay: Self.path + 5_000 * ms, trip: 2 * Self.path + 5_000 * ms), at: later)
    #expect(link.delivered == 10_000)
    #expect(link.bytesPerSecond == LinkEstimate.slowest)
    // A 100 KB frame, 250 ms beyond: 400 KB/s, which the link sent at what it delivers takes at once.
    link.add(Self.frame(100_000, delay: Self.path + 250 * ms, trip: 2 * Self.path + 250 * ms), at: later + 2_300 * ms)
    #expect(link.delivered == 400_000)
    #expect(link.bytesPerSecond >= LinkEstimate.rates.lowerBound)
  }

  @Test("a link that never pushed back is never sent under 200 KB/s, though what was sent shrank to little")
  func noPushBackNoLowFloor() {
    var link = LinkEstimate()
    let ms = Self.millisecond
    link.probed(oneWay: Self.path, at: 0)
    var from = 1_000 * ms
    for bytes in [10_000, 6_200, 3_800, 2_200, 1_200, 700] {
      Self.paced(&link, bytes, every: 20 * ms, from: from, until: from + 5_000 * ms)
      from += 5_000 * ms
    }
    #expect(link.cuts == 0)
    #expect(link.bytesPerSecond >= LinkEstimate.rates.lowerBound)
  }

  @Test("one slow sample and a quiet spell after it is no slow link: the floor holds without a second sample")
  func oneSlowSampleNoLowFloor() {
    var link = LinkEstimate()
    let ms = Self.millisecond
    let start = 1_000 * ms
    link.probed(oneWay: Self.path, at: 0)
    link.blocked(at: start - 10 * ms)
    link.add(Self.frame(50_000, delay: Self.path + 1_000 * ms, trip: 2 * Self.path + 1_000 * ms), at: start)
    #expect(link.delivered == 50_000)
    for step: UInt64 in 0..<40 {
      link.probed(oneWay: Self.path, at: start + step * 250 * ms)
    }
    // A caret every 200 ms, quickly there, sent too slowly to time.
    Self.paced(&link, 1_000, every: 200 * ms, from: start + 10_000 * ms, until: start + 13_000 * ms)
    #expect(link.bytesPerSecond == LinkEstimate.rates.lowerBound)
  }

  @Test("a large frame timed alone says what a slow link untimed so far carries, and never lowers what a fast one did")
  func largeFrameTimedAlone() {
    let ms = Self.millisecond
    var slow = LinkEstimate()
    slow.probed(oneWay: Self.path, at: 0)
    // 100 KB, 2 s beyond the path's least: 50 KB/s, with nothing before it to time a span against.
    slow.add(Self.frame(100_000, delay: Self.path + 2_000 * ms, trip: 2 * Self.path + 2_000 * ms), at: 2_100 * ms)
    #expect(slow.delivered == 50_000)
    // A second one, 400 ms beyond, 250 KB/s: not while the link isn't yet sent at what it delivers.
    slow.add(Self.frame(100_000, delay: Self.path + 400 * ms, trip: 2 * Self.path + 400 * ms), at: 5_000 * ms)
    #expect(slow.delivered == 50_000)
    var fast = LinkEstimate()
    fast.probed(oneWay: Self.path, at: 0)
    Self.steady(&fast, from: 200 * ms, until: 400 * ms)
    // 100 KB, 20 ms beyond: 5 MB/s, which a frame alone never claims above what spans timed.
    fast.add(Self.frame(100_000, delay: Self.path + 20 * ms, trip: 2 * Self.path + 20 * ms), at: 500 * ms)
    #expect(fast.delivered == 3_000_000)
    // 100 KB, 400 ms beyond: 250 KB/s, which lowers nothing.
    fast.add(Self.frame(100_000, delay: Self.path + 400 * ms, trip: 2 * Self.path + 400 * ms), at: 900 * ms)
    #expect(fast.delivered == 3_000_000)
  }

  @Test("a large frame is timed beyond the probes' least, though late frames had the path judged slower")
  func largeFrameTimedBeyondProbes() {
    var link = LinkEstimate()
    let ms = Self.millisecond
    link.probed(oneWay: Self.path, at: 0)
    // 50 KB a second on a path of 10 ms: each 50 KB frame arrives 1,010 ms after it left, alone.
    for step: UInt64 in 1...3 {
      link.add(Self.frame(50_000, delay: 1_010 * ms, trip: 1_020 * ms), at: step * 1_050 * ms)
    }
    #expect(link.delivered == 50_000)
  }

  // Whether frames held 60 ms after twelve on time leave room, once probes from `base` have swung by `by` over
  // `count` probes and then `steady` more came on the path's own delay.
  private static func roomAfter(probes count: UInt64, by: UInt64, steady: UInt64 = 0, base: UInt64 = path) -> Bool {
    var link = LinkEstimate()
    for index: UInt64 in 0..<count {
      link.probed(oneWay: base &+ (index % 5 == 0 ? 0 : by), at: index * 250 * millisecond)
    }
    for index: UInt64 in count..<(count + steady) {
      link.probed(oneWay: base, at: index * 250 * millisecond)
    }
    let start = (count + steady) * 250 * millisecond
    for index: UInt64 in 0..<16 {
      let sent = start + index * 16 * millisecond
      let delay = index < 12 ? base : base &+ 60 * millisecond
      link.add(frame(1_000, delay: delay, trip: 2 * path, ahead: 5_000), at: sent + 2 * path)
    }
    return link.hasRoom
  }

  @Test("the probes' swing is read once five have come, never from four")
  func swingFromFive() {
    #expect(!Self.roomAfter(probes: 4, by: 100 * Self.millisecond))
    #expect(Self.roomAfter(probes: 5, by: 100 * Self.millisecond))
  }

  @Test("the probes' swing is read from the last twenty: older spikes fall out")
  func swingRollsOver() {
    #expect(Self.roomAfter(probes: 20, by: 100 * Self.millisecond, steady: 12))
    #expect(!Self.roomAfter(probes: 20, by: 100 * Self.millisecond, steady: 16))
  }

  @Test("the probes' swing is read from their differences, so it holds across delays that wrap around zero")
  func swingAcrossWrap() {
    let below = UInt64.max - 50 * Self.millisecond
    #expect(Self.roomAfter(probes: 20, by: 100 * Self.millisecond, base: below))
    #expect(!Self.roomAfter(probes: 20, by: 0, base: below))
  }

  @Test("rare probe spikes leave no swing; frequent ones, as Wi-Fi's, make one")
  func swingSpikes() {
    #expect(!Self.roomAfter(probes: 20, by: 100 * Self.millisecond, steady: 16))
    #expect(Self.roomAfter(probes: 20, by: 100 * Self.millisecond))
  }

  @Test("a replayed run of probes, frames, holds and a stall paces the same at every step")
  func replayed() {
    var link = LinkEstimate()
    // Each step's rate, room, probing and cuts, a run of equal steps as one entry with its count.
    var trace: [(String, Int)] = []
    func note() {
      let step = "\(link.bytesPerSecond)/\(link.hasRoom ? 1 : 0)/\(link.isProbing ? 1 : 0)/\(link.cuts)"
      if trace.last?.0 == step {
        trace[trace.count - 1].1 += 1
      } else {
        trace.append((step, 1))
      }
    }
    let base = UInt64.max - 30 * Self.millisecond
    for step: UInt64 in 0..<60 {
      let at = step * 40 * Self.millisecond
      if step % 6 == 0 {
        link.probed(oneWay: base &+ (step % 4 == 0 ? 0 : 40 * Self.millisecond), at: at)
      }
      if step == 30 {
        link.blocked(at: at)
      }
      let held: UInt64 = step >= 20 && step < 28 ? 90 : step % 7 == 0 ? 25 : 0
      let bytes = step % 15 == 0 ? 60_000 : 8_000 + Int(step) * 100
      let delay = base &+ held * Self.millisecond
      link.add(Self.frame(bytes, delay: delay, trip: 20 * Self.millisecond, ahead: 9_000), at: at)
      note()
    }
    let runs = trace.map { "\($0.0)*\($0.1)" }
    #expect(
      runs == [
        "800000/1/0/0*15", "824062/1/1/0*1", "827812/1/1/0*1", "831562/1/1/0*6", "554375/1/0/0*1", "498937/0/0/0*2",
        "374202/0/0/1*2", "374202/1/0/1*1", "396765/1/0/1*3", "420689/1/0/1*3", "446055/1/0/1*3", "472950/1/0/1*3",
        "501467/1/0/1*3", "531704/1/0/1*3", "563763/1/0/1*3", "597756/1/0/1*3", "613125/1/0/1*7",
      ]
    )
  }

  @Test("a replayed run with side bytes and a link that fell behind paces the same at every step")
  func replayedBehind() {
    var link = LinkEstimate()
    link.probed(oneWay: Self.path, at: 0)
    var trace: [(String, Int)] = []
    func note() {
      let step =
        "\(link.bytesPerSecond)/\(link.delivered ?? 0)/\(link.carried)/\(link.hasRoom ? 1 : 0)/"
        + "\(link.isProbing ? 1 : 0)/\(link.cuts)/\(link.forgotten)"
      if trace.last?.0 == step {
        trace[trace.count - 1].1 += 1
      } else {
        trace.append((step, 1))
      }
    }
    // Frames every 10 ms, a file's bytes beside them every 50 ms; from step 40 they arrive ever later, the link
    // carrying a third of what leaves.
    for step: UInt64 in 0..<120 {
      let sent = step * 10 * Self.millisecond
      if step % 5 == 0 {
        link.sideSent(16_000, at: sent)
      }
      let late = step < 40 ? 0 : (step - 40) * 20 * Self.millisecond
      let delay = Self.path + late
      link.add(Self.frame(20_000, delay: delay, trip: delay + Self.path, ahead: 40_000), at: sent + delay + Self.path)
      note()
    }
    let runs = trace.map { "\($0.0)*\($0.1)" }
    #expect(
      runs == [
        "800000/0/800000/1/0/0/0*15", "3480000/2320000/2320000/1/1/0/0*27", "2320000/2320000/2320000/1/0/0/0*2",
        "2088000/2320000/2320000/0/0/0/0*3", "1440000/2320000/1440000/0/0/1/0*4", "1080000/2320000/1080000/0/0/2/0*4",
        "800000/2320000/800000/0/0/3/0*4", "600000/2320000/600000/0/0/4/0*4", "450000/2320000/450000/0/0/5/0*4",
        "337500/2320000/337500/0/0/6/0*4", "253125/2320000/253125/0/0/7/0*4", "200000/2320000/200000/0/0/8/0*4",
        "200000/2320000/200000/0/0/9/0*4", "200000/2320000/200000/0/0/10/0*4", "200000/2320000/200000/0/0/11/0*4",
        "200000/2320000/200000/0/0/12/0*4", "200000/2320000/200000/0/0/13/0*4", "200000/2320000/200000/0/0/14/0*4",
        "200000/2320000/200000/0/0/15/0*4", "200000/2053333/200000/0/0/16/0*1", "200000/1680000/200000/0/0/16/0*1",
        "200000/1413333/200000/0/0/16/0*1", "200000/1040000/200000/0/0/16/0*1", "200000/773333/200000/0/0/17/0*4",
        "200000/773333/200000/0/0/18/0*4", "200000/773333/200000/0/0/19/0*1",
      ]
    )
  }
}
