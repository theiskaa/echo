import EchoUI

/// Full screen as the person has it now: whether the Mac's picture fills the glass, which sides stand over it, and
/// whether the note that says how it works does. It is on from the person's word until their word, or the visit's end:
/// a lock, a reconnect or another display leaves it on. ``MobileController`` tells it what happened. Pure.
nonisolated struct FullScreen: Equatable, Sendable {
  /// Whether the picture fills the glass, while there is one.
  private(set) var isOn = false
  /// The sides brought in.
  private(set) var out: Set<StageStand.Side> = []
  /// Whether the note that says how it works shows, both sides standing with it.
  private(set) var teaches = false
  /// Whether Echo's keyboard is up with the keys on it, so none stand at the sides.
  private(set) var typing = false
  // Whether the sides stand until the person slides them out by hand, as with VoiceOver.
  private var stays = false

  /// It begins.
  ///
  /// - Parameter teaches: Whether the person is told how it works.
  mutating func enter(teaches: Bool) {
    isOn = true
    out = stays ? Self.both : []
    self.teaches = teaches
  }

  /// It is over.
  mutating func leave() {
    isOn = false
    out = []
    teaches = false
    typing = false
  }

  /// A finger slid a side in, or back out.
  ///
  /// - Parameters:
  ///   - side: Which.
  ///   - isOut: Whether it stands now.
  mutating func slid(_ side: StageStand.Side, isOut: Bool) {
    if isOut {
      out.insert(side)
    } else {
      out.remove(side)
    }
  }

  /// The sides make way, as the Mac was touched, nothing on them was used for a while, or something they open came;
  /// not where they stand for good.
  mutating func clear() {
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
    teaches = false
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
    out = stays && isOn ? Self.both : []
  }

  private static let both: Set<StageStand.Side> = [.leading, .trailing]
}
