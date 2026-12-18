/// Sharpen when still: once the picture has stopped changing, the parts last sent coarser than QP 22 go again,
/// finer, a step at a time, each step no more than 150 ms of the link and at least `leastGain` finer, but for the one
/// that makes it sharp; a second after the picture last went coarse, whatever small changes came since (a blinking
/// caret, a clock), on to the finest, as far as such a step fits. Text must end up readable, so a picture still not
/// sharp then goes to sharp in one step, however little finer, of at most a second of the link; on a link too slow for
/// that, to the finest that fits, and no further until the link carries twice as much, rather than one step so large
/// it holds the next keystroke back long. The first picture of a new stream or part, as after a zoom, takes that one
/// step at once, as long as nothing coarse was sent over it. A new picture always goes before the next step, and waits
/// at most for the step being sent.
struct Sharpening {
  // Long enough that ordinary typing (125–250 ms between keys) doesn't start it, short enough that a pause reads sharp.
  static let stillFor: UInt64 = 300_000_000
  // After this long still, the picture goes on from sharp to the finest the codec gives.
  static let longStill: UInt64 = 1_000_000_000
  // QP 22 is sharp text: 40 dB at 4:4:4 in the codec probe.
  static let sharp: UInt8 = 22
  // A step delays a new picture by at most this long. The codec probe's dense screen sharpened from QP 36 to 22 in two
  // steps of 313 and 349 KB: within 150 ms each at 2 MB/s and above, which is what sharp text in 0.5 s there needs.
  // Real desktops cost less, and the steps' own sizes teach the cost.
  static let stepBudget: UInt64 = 150_000_000

  // A step finer by less is barely seen and keeps the link busy for nothing, unless it makes the picture sharp.
  private static let leastGain: UInt8 = 4
  // The step that makes a still picture sharp after a second may take this long on the link: a whole 1920×1080 picture
  // at QP 22 is predicted at 134 KB, so 671 ms at 200 KB/s. Without a bound it took 2.5 s there for a whole
  // 3456×2234 screen, and a key typed meanwhile waited behind it.
  static let restBudget: UInt64 = 1_000_000_000

  /// The coarsest quantizer any part of the picture was last sent at, and how much of it.
  private(set) var coarse: (qp: UInt8, area: Int)?
  /// When a part of the picture last went coarse, which the second's wait for the finest counts from.
  private(set) var coarseAt: UInt64 = 0
  // The last step went as far as the link allows, short of sharp, at this rate: no more until the link carries twice
  // that, as a slow link that came back shows once a step crosses it.
  private var settledAt: Int?
  // Whether the coarse parts are the first picture of a new stream or part, as after a zoom, a move or a connect, with
  // nothing coarse sent over it since: text the person has only just come to, nothing typed, so it goes to sharp in one
  // step at once, as after a second still, rather than a step short of it first and the rest a second on. At 200 KB/s
  // that took a 1172×1170 part of the bench's page from its first picture to sharp in 1.3 to 1.5 s. A key frame that
  // only mends a frame lost on the link is no new picture: typing may go on over it.
  private var isNew = false

  /// A new picture went at `qp`, covering `area` pixels; coarse parts add up, sharp ones leave earlier coarse parts
  /// coarse. A small change, a typed letter or the caret, no coarser than the coarse parts already are, leaves the wait
  /// for the finest running: a caret blinking at the coarse parts' quantizer would otherwise hold it back for good.
  ///
  /// - Parameters:
  ///   - qp: Its quantizer.
  ///   - area: The pixels it changed.
  ///   - pixels: The whole picture's pixels.
  ///   - at: When it went.
  ///   - small: Whether it was a small change.
  ///   - first: Whether it was the first picture of a new stream or part.
  mutating func sent(qp: UInt8, area: Int, of pixels: Int, at: UInt64, small: Bool = false, first: Bool = false) {
    guard qp > Self.sharp else {
      return
    }
    isNew = first
    // Parts already sharpened to QP 22 stay out: only the new coarse area needs going over again.
    let earlier: (qp: UInt8, area: Int) = coarse.flatMap { $0.qp > Self.sharp ? $0 : nil } ?? (qp, 0)
    let older = earlier.area > 0
    coarse = (max(qp, earlier.qp), min(pixels, earlier.area + area))
    guard !small || !older || qp > earlier.qp else {
      return
    }
    coarseAt = at
    settledAt = nil
  }

  /// A new picture went at `qp`, finer than the coarse parts: the encoder made them as fine as it, so they are now that
  /// fine, as after a step, though the picture isn't still.
  ///
  /// - Parameter qp: Its quantizer.
  mutating func refined(to qp: UInt8) {
    guard let coarse, qp < coarse.qp else {
      return
    }
    self.coarse = qp > QualityRule.finest ? (qp, coarse.area) : nil
  }

  /// A sharpening step went at `qp`: the coarse parts are now that fine.
  ///
  /// - Parameters:
  ///   - qp: Its quantizer.
  ///   - at: When it was chosen, which says the budget it was chosen within.
  ///   - bytesPerSecond: The link's rate it was chosen at.
  mutating func stepped(to qp: UInt8, at: UInt64, bytesPerSecond: Int) {
    guard let coarse else {
      return
    }
    // A step a second on, or a new picture's one step, that left the picture short of sharp was the most the link
    // allows: no more until the picture goes coarse again, though what a step costs is learned lower meanwhile.
    if qp > Self.sharp, isNew || at >= coarseAt + Self.longStill {
      settledAt = bytesPerSecond
    }
    isNew = false
    // At the finest, nothing is left to do: no more wake-ups for it.
    self.coarse = qp > QualityRule.finest ? (qp, coarse.area) : nil
  }

  /// The quantizer of the next step, or nil when the picture is as sharp as it should be after `still` of stillness.
  ///
  /// - Parameters:
  ///   - still: How long the picture has been still.
  ///   - now: Host time, for how long ago it last went coarse.
  ///   - quality: What frames cost now.
  ///   - bytesPerSecond: The link's rate.
  /// - Returns: A finer quantizer: the finest whose step fits the budget, or sharp when that fits, however little
  ///   finer; after a second still, sharp, or the finest that fits a second of the link when even that doesn't; nil
  ///   when it is as sharp as it should be.
  func next(still: UInt64, now: UInt64, quality: QualityRule, bytesPerSecond: Int) -> UInt8? {
    guard still >= Self.stillFor, let coarse, settledAt.map({ bytesPerSecond >= 2 * $0 }) ?? true else {
      return nil
    }
    let long = now >= coarseAt + Self.longStill
    let target = long ? QualityRule.finest : Self.sharp
    // Going finer costs about the whole size at the new quantizer (36 to 28: 313 KB, against 172 KB for the
    // difference of the two sizes, in the codec probe).
    let fits = { (qp: UInt8, time: UInt64) in
      quality.predicted(changed: coarse.area, qp: qp) <= Double(bytesPerSecond) * Double(time) / 1_000_000_000
    }
    let steps = coarse.qp >= target + Self.leastGain ? target...(coarse.qp - Self.leastGain) : nil
    // A second on, or for a new picture, a step short of sharp goes only when sharp doesn't fit even the larger budget
    // below: one step to readable rather than two.
    let oneStep = long || isNew
    if let finer = steps?.first(where: { fits($0, Self.stepBudget) }), !oneStep || finer <= Self.sharp {
      return finer
    }
    // A picture sent at QP 23 to 25 is too close to sharp for a step of `leastGain`, yet its text isn't readable.
    guard coarse.qp > Self.sharp else {
      return nil
    }
    if fits(Self.sharp, Self.stepBudget) {
      return Self.sharp
    }
    guard oneStep else {
      return nil
    }
    let short = Self.sharp..<coarse.qp
    return short.first { fits($0, Self.restBudget) }
  }
}
