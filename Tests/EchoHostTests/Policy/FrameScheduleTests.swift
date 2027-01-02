import EchoWire
import Testing

@testable import EchoHost

struct FrameScheduleTests {
  private let screen = 3456 * 2234
  private let millisecond: UInt64 = 1_000_000
  // The shared Mac captures sixty times a second at most.
  private let interval: UInt64 = 1_000_000_000 / 60

  @Test("the first picture of a stream goes at once, as a key frame, and one encode is out at a time")
  func first() {
    var schedule = FrameSchedule(pixels: screen, captureInterval: interval)
    schedule.captured(changed: 1_000, at: 0)
    guard case .new(_, key: true) = schedule.next(at: 0) else {
      Issue.record("the first picture didn't go as a key frame")
      return
    }
    schedule.captured(changed: 1_000, at: 1)
    #expect(schedule.next(at: 1) == .wait(until: nil))
  }

  @Test("while the window is full the newest picture waits, and the acknowledgement lets it go")
  func window() {
    var schedule = FrameSchedule(pixels: screen, captureInterval: interval)
    schedule.captured(changed: screen, at: 0)
    _ = schedule.next(at: 0)
    schedule.encoded(id: 1, bytes: 400_000, qp: 44, changed: screen, sharpened: false, key: true, at: 0)
    schedule.captured(changed: screen, at: 1)
    guard case .wait(let until) = schedule.next(at: 1) else {
      Issue.record("a picture went with the window full")
      return
    }
    #expect(until == Pacer.overdue)
    schedule.acknowledged(1, received: 500 * millisecond, at: 500 * millisecond)
    guard case .new(_, key: false) = schedule.next(at: 500 * millisecond) else {
      Issue.record("the acknowledgement didn't let the picture go")
      return
    }
  }

  @Test("a bitrate-controlled stream still respects the delivery window and recovers after a dropped frame")
  func rateWindow() {
    var schedule = FrameSchedule(pixels: screen, captureInterval: interval, mode: .main420)
    schedule.captured(changed: screen, at: 0)
    #expect(schedule.next(at: 0) == .new(qp: QualityRule.reference, key: true))
    schedule.encoded(id: 1, bytes: 400_000, qp: 30, changed: screen, sharpened: false, key: true, at: 0)
    schedule.captured(changed: screen, at: 1)
    #expect(schedule.next(at: 1) == .wait(until: Pacer.overdue))
    schedule.dropped(1)
    #expect(schedule.next(at: 2) == .new(qp: QualityRule.reference, key: true))
  }

  @Test("a slower frame cap leaves the bitrate encoder's pacing reference unchanged")
  func cappedBitRate() {
    var schedule = FrameSchedule(pixels: screen, captureInterval: interval, mode: .main420)
    schedule.cap(.thirty)
    schedule.captured(changed: screen, at: 0)
    #expect(schedule.next(at: 0) == .new(qp: QualityRule.reference, key: true))
    schedule.encoded(
      id: 1,
      bytes: 2_000,
      qp: QualityRule.reference,
      changed: screen,
      sharpened: false,
      key: true,
      at: 0
    )
    schedule.acknowledged(1, received: millisecond, at: millisecond)
    schedule.captured(changed: 400_000, at: 3 * interval)
    #expect(schedule.next(at: 3 * interval) == .new(qp: QualityRule.reference, key: false))
  }

  @Test("a new stream keeps what was learned of the link, so its first picture isn't the coarsest")
  func restartKeepsLink() {
    var schedule = FrameSchedule(pixels: screen, captureInterval: interval)
    schedule.probed(20 * millisecond, oneWay: 0, at: 0)
    schedule.captured(changed: screen, at: 0)
    _ = schedule.next(at: 0)
    schedule.encoded(id: 1, bytes: 400_000, qp: 44, changed: screen, sharpened: false, key: true, at: 0)
    schedule.acknowledged(1, received: 10 * millisecond, at: 20 * millisecond)
    schedule.captured(changed: screen, at: 1)
    _ = schedule.next(at: 20 * millisecond)
    // A second key frame, so what frames cost isn't learned from it: 4 MB received 160 ms after the first, 25 MB/s.
    let sent = 20 * millisecond
    schedule.encoded(id: 2, bytes: 4_000_000, qp: 44, changed: screen, sharpened: false, key: true, at: sent)
    schedule.acknowledged(2, received: 170 * millisecond, at: 180 * millisecond)
    schedule.restart(pixels: screen)
    schedule.captured(changed: screen, at: 200 * millisecond)
    guard case .new(let qp, key: true) = schedule.next(at: 200 * millisecond) else {
      Issue.record("the new stream's first picture didn't go")
      return
    }
    #expect(qp < QualityRule.coarsest)
  }

  @Test("a viewer that asks for 30 pictures a second gets each as fine as its longer time on the link allows")
  func cappedIsFiner() {
    func second(cap: FrameCap) -> UInt8? {
      var schedule = FrameSchedule(pixels: screen, captureInterval: interval)
      schedule.cap(cap)
      schedule.captured(changed: 1_000, at: 0)
      _ = schedule.next(at: 0)
      schedule.encoded(id: 1, bytes: 2_000, qp: 18, changed: 1_000, sharpened: false, key: true, at: 0)
      schedule.acknowledged(1, received: millisecond, at: millisecond)
      schedule.captured(changed: 400_000, at: 3 * interval)
      guard case .new(let qp, key: false) = schedule.next(at: 3 * interval) else {
        return nil
      }
      return qp
    }
    guard let capped = second(cap: .thirty), let free = second(cap: .sixty) else {
      Issue.record("the second picture didn't go")
      return
    }
    #expect(capped < free)
  }

  @Test("a still coarse picture is sharpened once it has been still long enough, and says when that will be")
  func sharpens() {
    var schedule = FrameSchedule(pixels: screen, captureInterval: interval)
    schedule.captured(changed: screen, at: 0)
    _ = schedule.next(at: 0)
    schedule.encoded(id: 1, bytes: 20_000, qp: 44, changed: screen, sharpened: false, key: true, at: 0)
    schedule.acknowledged(1, received: 10 * millisecond, at: 20 * millisecond)
    #expect(schedule.next(at: 100 * millisecond) == .wait(until: Sharpening.stillFor))
    // On this slow link no step of four QP fits 150 ms of it, so the key frame's new picture goes to sharp in one step.
    #expect(schedule.next(at: Sharpening.stillFor) == .sharpen(qp: Sharpening.sharp))
  }

  @Test("a key frame that mends a frame lost on the link waits the second for its step to sharp, as typing may go on")
  func mendingKeyWaits() {
    var schedule = FrameSchedule(pixels: screen, captureInterval: interval)
    schedule.captured(changed: screen, at: 0)
    _ = schedule.next(at: 0)
    schedule.encoded(id: 1, bytes: 20_000, qp: 44, changed: screen, sharpened: false, key: true, at: 0)
    schedule.dropped(1)
    guard case .new(_, key: true) = schedule.next(at: 10 * millisecond) else {
      Issue.record("no key frame followed the dropped one")
      return
    }
    schedule.encoded(id: 2, bytes: 20_000, qp: 44, changed: screen, sharpened: false, key: true, at: 10 * millisecond)
    schedule.acknowledged(2, received: 20 * millisecond, at: 30 * millisecond)
    let wait = schedule.next(at: Sharpening.stillFor)
    #expect(wait == .wait(until: 10 * millisecond + Sharpening.longStill))
  }

  @Test("a picture whose encode failed waits again, as a key frame if it was one")
  func failed() {
    var schedule = FrameSchedule(pixels: screen, captureInterval: interval)
    schedule.captured(changed: 1_000, at: 0)
    let step = schedule.next(at: 0)
    schedule.failed(step, changed: 1_000)
    guard case .new(_, key: true) = schedule.next(at: 1) else {
      Issue.record("the failed picture didn't go again")
      return
    }
  }

  @Test("a key frame asked for while the screen is still goes at once, rather than waiting for something to move")
  func keyFrameWhenStill() {
    var schedule = FrameSchedule(pixels: screen, captureInterval: interval)
    schedule.captured(changed: screen, at: 0)
    _ = schedule.next(at: 0)
    schedule.encoded(id: 1, bytes: 40_000, qp: 30, changed: screen, sharpened: false, key: true, at: 0)
    schedule.acknowledged(1, received: millisecond, at: millisecond)
    schedule.requestKeyFrame()
    guard case .new(_, key: true) = schedule.next(at: 2 * millisecond) else {
      Issue.record("the key frame waited for the screen to change")
      return
    }
  }

  @Test("a frame that never left, on a still screen, is followed at once by a key frame, not a sharpening step")
  func droppedWhenStill() {
    var schedule = FrameSchedule(pixels: screen, captureInterval: interval)
    schedule.captured(changed: screen, at: 0)
    _ = schedule.next(at: 0)
    schedule.encoded(id: 1, bytes: 40_000, qp: 30, changed: screen, sharpened: false, key: true, at: 0)
    schedule.dropped(1)
    guard case .new(_, key: true) = schedule.next(at: millisecond) else {
      Issue.record("no key frame followed the dropped one")
      return
    }
  }

  @Test("a frame that never left makes the next one a key frame")
  func dropped() {
    var schedule = FrameSchedule(pixels: screen, captureInterval: interval)
    schedule.captured(changed: 1_000, at: 0)
    _ = schedule.next(at: 0)
    schedule.encoded(id: 1, bytes: 2_000, qp: 18, changed: 1_000, sharpened: false, key: true, at: 0)
    schedule.dropped(1)
    schedule.captured(changed: 1_000, at: 1)
    guard case .new(_, key: true) = schedule.next(at: 1) else {
      Issue.record("the next frame wasn't a key frame")
      return
    }
  }

  @Test("side bytes that left are counted in what the link delivered")
  func sideBytes() {
    // 15 KB frames every 10 ms on a 10 ms path, and as many side bytes beside each when `beside`.
    func delivered(beside: Bool) -> Int? {
      var schedule = FrameSchedule(pixels: screen, captureInterval: interval)
      let path = 10 * millisecond
      for index in UInt64(0)..<20 {
        let at = index * 10 * millisecond
        schedule.probed(2 * path, oneWay: path, at: at)
        schedule.captured(changed: screen / 100, at: at)
        _ = schedule.next(at: at)
        let id = UInt32(index + 1)
        schedule.encoded(id: id, bytes: 15_000, qp: 30, changed: screen / 100, sharpened: false, key: false, at: at)
        if beside {
          schedule.sideSent(15_000, at: at + 5 * millisecond)
        }
        schedule.acknowledged(id, received: at + path, at: at + 2 * path)
      }
      return schedule.delivered
    }
    let alone = delivered(beside: false) ?? 0
    #expect(alone > 0)
    #expect(delivered(beside: true) == 2 * alone)
  }

  @Test("a picture kept for the next session sends nothing until that session says what it shows, then a key frame")
  func keptForNextSession() {
    var schedule = FrameSchedule(pixels: screen, captureInterval: interval)
    schedule.captured(changed: 1_000, at: 0)
    _ = schedule.next(at: 0)
    schedule.encoded(id: 1, bytes: 10_000, qp: 30, changed: 1_000, sharpened: false, key: true, at: 0)
    schedule.linkChanged()
    schedule.captured(changed: 1_000, at: millisecond)
    #expect(schedule.next(at: millisecond) == .wait(until: nil))
    schedule.viewerShows()
    guard case .new(_, key: true) = schedule.next(at: 2 * millisecond) else {
      Issue.record("the next session's first frame wasn't a key frame")
      return
    }
  }

  @Test("a picture kept for the next session on a still screen sends that session a key frame, not a sharpening step")
  func keptStillSendsKey() {
    var schedule = FrameSchedule(pixels: screen, captureInterval: interval)
    schedule.captured(changed: screen, at: 0)
    _ = schedule.next(at: 0)
    schedule.encoded(id: 1, bytes: 10_000, qp: 24, changed: screen, sharpened: false, key: true, at: 0)
    schedule.acknowledged(1, received: millisecond, at: millisecond)
    schedule.linkChanged()
    schedule.viewerShows()
    let later = 2 * Sharpening.longStill
    guard case .new(_, key: true) = schedule.next(at: later) else {
      Issue.record("the next session's first frame wasn't a key frame")
      return
    }
  }

  @Test(
    "a viewer capped at 30 gets new pictures and sharpening steps 33 ms apart, give or take half a capture, and a key frame it asks for at once"
  )
  func capped() {
    let gap: UInt64 = 1_000_000_000 / 30
    var schedule = FrameSchedule(pixels: screen, captureInterval: interval)
    schedule.cap(.thirty)
    schedule.captured(changed: 1_000, at: 0)
    _ = schedule.next(at: 0)
    schedule.encoded(id: 1, bytes: 2_000, qp: 18, changed: 1_000, sharpened: false, key: true, at: 0)
    schedule.acknowledged(1, received: millisecond, at: millisecond)
    // A capture half an interval short of the gap goes as it arrives.
    let early = gap - interval / 2
    schedule.captured(changed: 1_000, at: early)
    guard case .new(_, key: false) = schedule.next(at: early) else {
      Issue.record("the picture didn't go half a capture interval ahead of the gap")
      return
    }
    schedule.encoded(id: 2, bytes: 2_000, qp: 40, changed: 1_000, sharpened: false, key: false, at: early)
    schedule.acknowledged(2, received: early + millisecond, at: early + millisecond)
    let still = early + Sharpening.stillFor
    #expect(schedule.next(at: still) == .sharpen(qp: Sharpening.sharp))
    schedule.encoded(id: 3, bytes: 2_000, qp: Sharpening.sharp, changed: 0, sharpened: true, key: false, at: still)
    schedule.acknowledged(3, received: still + millisecond, at: still + millisecond)
    schedule.requestKeyFrame()
    guard case .new(_, key: true) = schedule.next(at: still + millisecond) else {
      Issue.record("the key frame asked for waited for the gap")
      return
    }
  }

  @Test("a viewer capped at 30 gets every second capture of a steady 60, never one 17 or 50 ms after the last")
  func cappedAtThirty() {
    for seed in seeds {
      let gaps = steadyMotion(cap: .thirty, seed: seed)
      #expect(gaps.count > 290)
      #expect(gaps.allSatisfy { $0 == 2 })
    }
  }

  @Test("a viewer capped at 15 gets every fourth capture, never one 50 or 83 ms after the last")
  func cappedAtFifteen() {
    for seed in seeds {
      let gaps = steadyMotion(cap: .fifteen, seed: seed)
      #expect(gaps.count > 140)
      #expect(gaps.allSatisfy { $0 == 4 })
    }
  }

  @Test("a lone change under a cap of 30 goes within a capture interval and a half of its capture")
  func loneChange() {
    var schedule = FrameSchedule(pixels: screen, captureInterval: interval)
    schedule.cap(.thirty)
    schedule.captured(changed: 1_000, at: 0)
    _ = schedule.next(at: 0)
    schedule.encoded(id: 1, bytes: 2_000, qp: 18, changed: 1_000, sharpened: false, key: true, at: 0)
    schedule.acknowledged(1, received: millisecond, at: millisecond)
    // Too soon after the last picture, with no capture after it: it waits for the one that would come, half an
    // interval past its time, and then goes.
    schedule.captured(changed: 1_000, at: millisecond)
    let due = millisecond + interval + interval / 2
    #expect(schedule.next(at: millisecond) == .wait(until: due))
    #expect(schedule.next(at: due - 1) == .wait(until: due))
    guard case .new(_, key: false) = schedule.next(at: due) else {
      Issue.record("the lone change didn't go once the capture after it was overdue")
      return
    }
    schedule.encoded(id: 2, bytes: 2_000, qp: 18, changed: 1_000, sharpened: false, key: false, at: due)
    schedule.acknowledged(2, received: due + millisecond, at: due + millisecond)
    // One long after the last picture goes at once.
    let later = due + 500 * millisecond
    schedule.captured(changed: 1_000, at: later)
    guard case .new(_, key: false) = schedule.next(at: later) else {
      Issue.record("a change long after the last picture waited")
      return
    }
  }

  @Test("an uncapped viewer's pictures go as they did")
  func uncapped() {
    for seed in seeds {
      let never = steadyMotion(cap: nil, seed: seed)
      let sixty = steadyMotion(cap: .sixty, seed: seed)
      #expect(never.count > 590)
      #expect(never.allSatisfy { $0 == 1 })
      #expect(sixty == never)
    }
  }

  @Test("a picture kept for the next session drops the cap, as every session starts at 60 until its viewer says")
  func keptDropsCap() {
    var schedule = FrameSchedule(pixels: screen, captureInterval: interval)
    schedule.cap(.fifteen)
    schedule.captured(changed: 1_000, at: 0)
    _ = schedule.next(at: 0)
    schedule.encoded(id: 1, bytes: 10_000, qp: 30, changed: 1_000, sharpened: false, key: true, at: 0)
    schedule.linkChanged()
    schedule.viewerShows()
    schedule.captured(changed: 1_000, at: millisecond)
    _ = schedule.next(at: millisecond)
    schedule.encoded(id: 2, bytes: 10_000, qp: 30, changed: 1_000, sharpened: false, key: true, at: millisecond)
    schedule.acknowledged(2, received: 2 * millisecond, at: 2 * millisecond)
    schedule.captured(changed: 1_000, at: 2 * millisecond)
    guard case .new(_, key: false) = schedule.next(at: 2 * millisecond) else {
      Issue.record("the next session's picture waited for the old cap")
      return
    }
  }

  @Test("a new stream keeps the viewer's cap, so its second picture waits for the gap")
  func restartKeepsCap() {
    var schedule = FrameSchedule(pixels: screen, captureInterval: interval)
    schedule.cap(.thirty)
    schedule.restart(pixels: screen)
    schedule.captured(changed: 1_000, at: 0)
    _ = schedule.next(at: 0)
    schedule.encoded(id: 1, bytes: 2_000, qp: 18, changed: 1_000, sharpened: false, key: true, at: 0)
    schedule.acknowledged(1, received: millisecond, at: millisecond)
    schedule.captured(changed: 1_000, at: millisecond)
    #expect(schedule.next(at: millisecond) == .wait(until: millisecond + interval + interval / 2))
  }

  // Runs of the model below, each with delays of its own.
  private let seeds: [UInt64] = [1, 2, 3, 5, 8, 13, 21, 34]

  // Ten seconds of a screen that changes at every capture, as the picture runs the schedule: each capture arrives
  // 0.1 to 4 ms after its time; the picture's one wake, armed for the moment the schedule names unless a sooner one
  // stands, fires 0.01 to 1.5 ms late; and each picture is acknowledged 1 to 30 ms after it went, when the picture
  // asks the schedule again, as it does at every event. Returns how many captures apart the pictures that went were,
  // after the first.
  private func steadyMotion(cap: FrameCap?, seed: UInt64) -> [Int] {
    var random = seed
    // A delay in a range, by a fixed generator, so every run is the same.
    func delay(_ range: ClosedRange<UInt64>) -> UInt64 {
      random = random &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
      return range.lowerBound + (random >> 33) % (range.upperBound - range.lowerBound + 1)
    }
    var schedule = FrameSchedule(pixels: screen, captureInterval: interval)
    if let cap {
      schedule.cap(cap)
    }
    var went: [Int] = []
    var newest = 0
    var ids: UInt32 = 0
    var wake: (at: UInt64, fires: UInt64)?
    var acknowledgements: [(at: UInt64, id: UInt32)] = []
    // What the picture does at each event: it asks the schedule, sends the newest capture when told, and arms its
    // wake.
    func proceed(_ now: UInt64) {
      while true {
        switch schedule.next(at: now) {
        case .new(let qp, let key):
          ids += 1
          went.append(newest)
          // The first picture is taken as sharp, so no change goes over coarse parts: only the spacing counts here.
          let sent = key ? QualityRule.finest : qp
          schedule.encoded(id: ids, bytes: 2_000, qp: sent, changed: 1_000, sharpened: false, key: key, at: now)
          acknowledgements.append((now + delay(1_000_000...30_000_000), ids))
        case .sharpen(let qp):
          ids += 1
          schedule.encoded(id: ids, bytes: 2_000, qp: qp, changed: 0, sharpened: true, key: false, at: now)
          acknowledgements.append((now + delay(1_000_000...30_000_000), ids))
        case .wait(let until):
          if let until, wake.map({ until < $0.at }) ?? true {
            wake = (until, max(until, now) + delay(10_000...1_500_000))
          }
          return
        }
      }
    }
    // The wake and the acknowledgements due before a moment, in their order.
    func settle(before moment: UInt64) {
      while true {
        let next = acknowledgements.min { $0.at < $1.at }
        if let armed = wake, armed.fires < moment, next.map({ armed.fires <= $0.at }) ?? true {
          wake = nil
          proceed(armed.fires)
        } else if let next, next.at < moment {
          acknowledgements.removeAll { $0.id == next.id }
          schedule.acknowledged(next.id, received: next.at, at: next.at)
          proceed(next.at)
        } else {
          return
        }
      }
    }
    for capture in 0..<600 {
      let arrives = UInt64(capture) * interval + delay(100_000...4_000_000)
      settle(before: arrives)
      newest = capture
      schedule.captured(changed: 1_000, at: arrives)
      proceed(arrives)
    }
    return zip(went.dropFirst(), went)
      .map { $0 - $1 }
  }

  @Test("the count of cuts never goes back as the link is learned afresh for a kept picture's next session")
  func cutsOnlyGrow() {
    var schedule = FrameSchedule(pixels: 1_000, captureInterval: 16_666_667)
    schedule.blocked(at: 1_000_000_000)
    schedule.blocked(at: 2_000_000_000)
    #expect(schedule.cuts == 2)
    schedule.linkChanged()
    #expect(schedule.cuts == 2)
    #expect(schedule.resets == 1)
    schedule.blocked(at: 3_000_000_000)
    #expect(schedule.cuts == 3)
  }
}
