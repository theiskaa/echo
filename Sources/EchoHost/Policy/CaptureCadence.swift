/// How long a new picture has until the next one comes, learned from when they were captured: a video of 30 a second
/// leaves each twice the time a scroll at 60 does, and so twice the bytes at the same rate of the link.
struct CaptureCadence {
  /// The least time a picture has: capture is never faster than 60 a second, and a picture sized for this arrives
  /// within a frame's time at the link's rate. Replayed against modelled links, a thirtieth of a second held a
  /// link-limited scroll to about 31 frames a second, this to about 51, a little coarser.
  static let quickest: UInt64 = 16_666_667
  /// The most, a film's 24 a second, however seldom pictures come: what a picture takes to cross the link is delay a
  /// person sees. On modelled links, against a sixtieth of a second for every picture, 24 a second went from QP 44 to
  /// 20 and from 15 to 22 ms at the median at 20 MB/s, over 3.8 million changed pixels; from 20 to 52 ms at 8 MB/s;
  /// and at 3 MB/s, over 1.6 million, from QP 43 to 20 and from 26 to 48 ms, 21.6 pictures a second arriving of the 24.
  /// Nothing shorter will do: at 33 ms, or nine tenths of the time between its pictures, 24 a second filled less than
  /// the link, was taken for all it carries, and went at QP 44 again.
  static let slowest: UInt64 = 41_666_667
  // After a pause this long what comes is new, as a scroll's first picture, and goes as quickly as it can.
  private static let pause: UInt64 = 100_000_000
  // How much of each new gap counts, as a display at 60 Hz shows 40 a second as gaps of one and two refreshes in turn.
  // Chosen, not measured: a scroll that takes over from a video has its own slot within about eight pictures.
  private static let learning = 0.25

  /// The time a new picture has now, in nanoseconds.
  private(set) var slot = quickest
  private var last: UInt64?

  /// A new picture was captured.
  ///
  /// - Parameter at: When, in host time.
  mutating func captured(at: UInt64) {
    defer { last = at }
    guard let last, at > last, at - last < Self.pause else {
      slot = Self.quickest
      return
    }
    let gap = Double(min(max(at - last, Self.quickest), Self.slowest))
    slot = UInt64(Double(slot) + (gap - Double(slot)) * Self.learning)
  }
}
