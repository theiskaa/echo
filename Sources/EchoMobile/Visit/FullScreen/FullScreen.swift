/// Full screen as the person has it now: whether the Mac's picture fills the glass, whether the two sides stand over
/// it, which come and go together, and whether the note that says how it works does. It is on from the person's word
/// until their word, or the visit's end: a lock, a reconnect or another display leaves it on. ``MobileController``
/// tells it what happened. Pure.
nonisolated struct FullScreen: Equatable, Sendable {
  // How it began, while that still says what stands.
  private enum Beginning {
    case greets
    case teaches
  }

  /// Whether the picture fills the glass, while there is one.
  private(set) var isOn = false
  /// Whether the sides stand over it.
  private(set) var isOut = false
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
  /// Whether the sides stand until the person slides them out by hand, as with VoiceOver.
  private(set) var stays = false
  // Whether the last touch of the Mac made the sides go, so the same tap doesn't bring them again.
  private var wentByTouch = false
  private var beginning: Beginning?

  /// It begins, both sides standing.
  ///
  /// - Parameter teaches: Whether the person is told how it works.
  mutating func enter(teaches: Bool) {
    isOn = true
    isOut = true
    beginning = teaches ? .teaches : stays ? nil : .greets
    wentByTouch = false
  }

  /// It is over.
  mutating func leave() {
    self = FullScreen()
  }

  /// The person slid the sides in, or back out, or tapped their handle.
  ///
  /// - Parameter isOut: Whether they stand now.
  mutating func slid(isOut: Bool) {
    greeted()
    self.isOut = isOut
  }

  /// Whether a touch of the Mac is one to tell (``touched()``): it takes the sides away, where the person has it so or
  /// full screen just began, or, with them gone, it is the one after that did, which lets a tap bring them again.
  ///
  /// - Parameter goes: When the person has what the sides brought go away.
  /// - Returns: Whether it is.
  func answersTouch(where goes: FullScreenGoes) -> Bool {
    isOut ? greets || goes == .touch : wentByTouch
  }

  /// The Mac was touched: the sides make way.
  mutating func touched() {
    let stood = isOut
    clear()
    wentByTouch = stood && !isOut
  }

  /// The sides come in by themselves, but not where the last touch just made them go.
  mutating func comes() {
    if isOn, !teaches, !wentByTouch {
      isOut = true
    }
  }

  /// The sides make way, as the Mac was touched, nothing on them was used for a while, or something they open came;
  /// not where they stand for good, or beside the note that says how they work.
  mutating func clear() {
    greeted()
    isOut = isOut && (stays || teaches)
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
    isOut = stays && isOn
  }

  // The person saw what the sides bring as it began, but goes on being told how it works.
  private mutating func greeted() {
    if greets {
      beginning = nil
    }
  }
}
