#if DEBUG
  import Testing

  @testable import EchoMobile

  struct FrameCountTests {
    @Test("a refresh missed at 120 a second counts as late, as it would not by 60 a second's interval")
    func missedAtProMotion() {
      var count = FrameCount()
      let interval = 1.0 / 120
      var time = 10.0
      count.add(at: time, interval: interval)
      for gap in [1.0, 1, 2, 1, 1] {
        time += gap * interval
        count.add(at: time, interval: interval)
      }
      #expect(count.frames == 5)
      #expect(count.late == 1)
      #expect(abs(count.worst - 2 * interval) < 1e-12)
    }

    @Test("refreshes on time at 60 a second come late none, a little jitter included")
    func onTimeAtSixty() {
      var count = FrameCount()
      let interval = 1.0 / 60
      var time = 3.0
      count.add(at: time, interval: interval)
      for jitter in [0.0, 0.0005, -0.0005, 0.001] {
        time += interval + jitter
        count.add(at: time, interval: interval)
      }
      #expect(count.frames == 4)
      #expect(count.late == 0)
    }

    @Test("a screen going from 60 refreshes a second to 120 counts none late, each gap judged by the refresh before")
    func rateChanges() {
      var count = FrameCount()
      var time = 5.0
      count.add(at: time, interval: 1.0 / 60)
      time += 1.0 / 60
      count.add(at: time, interval: 1.0 / 120)
      time += 1.0 / 120
      count.add(at: time, interval: 1.0 / 120)
      #expect(count.frames == 2)
      #expect(count.late == 0)
    }

    @Test("the first refresh only starts the count")
    func firstStarts() {
      var count = FrameCount()
      #expect(count.add(at: 1, interval: 1.0 / 60) == nil)
      #expect(count.frames == 0)
    }
  }
#endif
