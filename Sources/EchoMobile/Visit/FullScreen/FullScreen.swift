import EchoUI

/// Full screen as the person has it now: whether the Mac's picture fills the glass, which sides stand over it, and
/// whether the note that says how it works does. It is on from the person's word until their word, or the visit's end:
/// a lock, a reconnect or another display leaves it on. ``MobileController`` tells it what happened. Pure.
nonisolated struct FullScreen: Equatable, Sendable {
  // How it began, while that still says what stands.
  private enum Beginning {
    case greets
    case teaches
  }

  /// Whether the picture fills the glass, while there is one.
  private(set) var isOn = false
  /// The sides brought in.
  private(set) var out: Set<StageStand.Side> = []
  /// Whether both sides stand because it just began, so the person sees what is there; they go once nothing on them is
  /// used for a while, or as the Mac is touched, however the person has them go.
  var greets: Bool {
    beginning == .greets
  }
  /// Whether the note that says how it works shows, both sides standing with it.
  var teaches: Bool {
    beginning == .teaches
  }
  /// Whether Echo's keyboard is up with the keys on it, so none stand at the sides.
  private(set) var typing = false
  /// Whether the last touch of the Mac made the sides go, so the same tap doesn't bring them again.
  private(set) var wentByTouch = false
  /// Whether the sides stand until the person slides them out by hand, as with VoiceOver.
  private(set) var stays = false
  private var beginning: Beginning?

  /// It begins, both sides standing.
  ///
  /// - Parameter teaches: Whether the person is told how it works.
  mutating func enter(teaches: Bool) {
    isOn = true
    out = Self.both
    beginning = teaches ? .teaches : stays ? nil : .greets
    wentByTouch = false
  }

  /// It is over.
  mutating func leave() {
    isOn = false
    out = []
    beginning = nil
    typing = false
    stays = false
  }

  /// A finger slid a side in, or back out.
  ///
  /// - Parameters:
  ///   - side: Which.
  ///   - isOut: Whether it stands now.
  mutating func slid(_ side: StageStand.Side, isOut: Bool) {
    greeted()
    if isOut {
      out.insert(side)
    } else {
      out.remove(side)
    }
  }

  /// The Mac was touched: the sides make way.
  mutating func touched() {
    wentByTouch = !out.isEmpty && !stays
    clear()
  }

  /// Sides come in by themselves, where none stand and the last touch didn't just make them go.
  ///
  /// - Parameter sides: Which.
  mutating func brings(_ sides: Set<StageStand.Side>) {
    if isOn, out.isEmpty, !teaches, !wentByTouch {
      out = sides
    }
  }

  /// The sides make way, as the Mac was touched, nothing on them was used for a while, or something they open came;
  /// not where they stand for good.
  mutating func clear() {
    greeted()
    if !stays {
      out = []
    }
  }

  /// Echo's keyboard came up with the keys on it, or went: the sides make way for it, and once it goes the Mac is clear
  /// again.
  ///
  /// - Parameter typing: Whether it is up.
  mutating func types(_ typing: Bool) {
    guard typing != self.typing else {
      return
    }
    self.typing = typing
    clear()
  }

  /// The person read how it works.
  mutating func understood() {
    beginning = nil
    clear()
  }

  /// Whether the sides stand for good, as with VoiceOver, from now on.
  ///
  /// - Parameter stays: Whether they do.
  mutating func stands(_ stays: Bool) {
    guard stays != self.stays else {
      return
    }
    self.stays = stays
    greeted()
    out = stays && isOn ? Self.both : []
  }

  // The person saw what the sides bring as it began, but goes on being told how it works.
  private mutating func greeted() {
    if greets {
      beginning = nil
    }
  }

  private static let both: Set<StageStand.Side> = [.leading, .trailing]
}
