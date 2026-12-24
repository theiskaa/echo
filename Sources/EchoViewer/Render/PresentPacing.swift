/// When the viewer draws. Drawing every frame as it decodes queues presents behind the display's refresh, a frame
/// late each time; waiting for each present to land halves the frame rate, as one takes more than a refresh to reach
/// the glass. So a picture goes when nothing is on its way, or once a refresh has passed since the last went; one
/// that comes sooner waits, a newer one takes its place, and the newest goes when the last lands or the refresh
/// passes, whichever is first. A present that lands after a newer one went only lets the next go a little sooner.
///
/// Only one decoded picture ever waits here, and a newer one simply takes its place. That is not the frames waiting
/// to be decoded before it: each of those is made from the one before, so they wait in order until a key frame takes
/// the place of them all (``FrameBacklog``).
///
/// The refresh is learned from when presents land, as the shortest gap between two landings. It starts at 120 Hz, and
/// a 60 Hz display is found within a few frames. On a faster one, even pictures at 60 a second land two refreshes
/// apart, so it learns their pace, 16.7 ms. That rarely holds one back, as any landing lets the next go: at most 8 in
/// 100 more than the true refresh would, in a model of this type at 60 pictures a second uneven by up to 8 ms.
struct PresentPacing<Picture> {
  /// One refresh at 120 Hz, until presents landing say otherwise.
  static var fastest: UInt64 {
    8_333_333
  }
  // Gaps outside this are not one refresh: a display never refreshes faster than 240 Hz, and a gap of two 60 Hz
  // refreshes or more is a pause between pictures.
  private static var gaps: ClosedRange<UInt64> {
    4_000_000...33_000_000
  }
  private static var remembered: Int {
    16
  }

  /// The shortest gap between two landings of late, taken for one refresh; ``fastest`` until two have landed.
  private(set) var interval = fastest
  /// ``interval`` once a landing has taught it, for the log; nil while it is only where it starts.
  var learned: UInt64? {
    recentGaps.isEmpty ? nil : interval
  }
  private var lastLanded: UInt64?
  private var recentGaps: [UInt64] = []
  private var pending = false
  private var lastDraw: UInt64?
  private var waiting: Picture?
  // When the wake-up handed out by `wakeToSet()` comes, until a wake-up comes.
  private var wakeSet: UInt64?

  /// When a picture that waits may go, so a wake-up then draws it even if nothing else happens.
  var wakeAt: UInt64? {
    guard waiting != nil, let lastDraw else {
      return nil
    }
    return lastDraw + interval
  }

  /// When to set a wake-up, asked after every picture and every wake-up: ``wakeAt``, unless one is already set for
  /// then or sooner, so a picture that waits always has a wake-up coming by its time.
  ///
  /// - Returns: The host time to wake at, or nil when no wake-up is needed.
  mutating func wakeToSet() -> UInt64? {
    guard let wakeAt, wakeAt < wakeSet ?? .max else {
      return nil
    }
    wakeSet = wakeAt
    return wakeAt
  }

  /// A picture is ready to draw.
  ///
  /// - Parameters:
  ///   - picture: The picture.
  ///   - now: Host time.
  /// - Returns: The picture to draw now, or nil when it waits.
  mutating func ready(_ picture: Picture, at now: UInt64) -> Picture? {
    if pending, let lastDraw, now < lastDraw + interval {
      waiting = picture
      return nil
    }
    return draw(picture, at: now)
  }

  /// The picture last drawn reached the screen.
  ///
  /// - Parameters:
  ///   - now: Host time.
  ///   - landed: When it reached the glass, if the display said, in host time.
  /// - Returns: The newest picture that waited, to draw now, if any.
  mutating func presented(at now: UInt64, landed: UInt64?) -> Picture? {
    pending = false
    if let landed {
      learn(landed)
    }
    return waiting.map { draw($0, at: now) }
  }

  /// A wake-up came: the one set is spent, so ``wakeToSet()`` sets another while a picture still waits.
  ///
  /// - Parameter now: Host time.
  /// - Returns: The picture that waited, once a refresh has passed since the last went.
  mutating func due(at now: UInt64) -> Picture? {
    wakeSet = nil
    guard let waiting, let wakeAt, now >= wakeAt else {
      return nil
    }
    return draw(waiting, at: now)
  }

  /// The picture handed over couldn't be drawn: nothing is on its way.
  mutating func notDrawn() {
    pending = false
  }

  private mutating func learn(_ landed: UInt64) {
    defer { lastLanded = landed }
    guard let lastLanded, landed > lastLanded, Self.gaps.contains(landed - lastLanded) else {
      return
    }
    recentGaps.append(landed - lastLanded)
    if recentGaps.count > Self.remembered {
      recentGaps.removeFirst()
    }
    interval = recentGaps.min() ?? interval
  }

  private mutating func draw(_ picture: Picture, at now: UInt64) -> Picture {
    waiting = nil
    pending = true
    lastDraw = now
    return picture
  }
}
