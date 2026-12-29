import Carbon.HIToolbox
import EchoWire

/// Tells input that waited out a stall from input sent now. The two Macs' clocks differ, so an arrival's delay (its
/// arrival here minus its send time there) means something only against the quickest delay seen: input that arrives
/// more than a second behind that waited somewhere, and the person has moved on, so a click or a shortcut posted now
/// would act on whatever is in front by then. Typing is still posted then, but only where nothing but the viewer's own
/// input moved focus here since it was typed, so it lands where it was meant to. Once any of them was dropped, so is
/// all that was typed or pressed before it came, late or not, as it was meant to come after, until a click in time says
/// again where it goes. Letting go of a key or a button, or ending a scroll, is always posted, so nothing stays down,
/// and so is Caps Lock, which turns on and off. Any other modifier's own key that isn't posted is only held, for what
/// goes after it to go with: two posted in a row, the keys they were held for dropped, would be a shortcut of their
/// own, as Siri's and Dictation's are. Frame acknowledgements set the quickest delay too: they ride the same lane from
/// the same clock, and a picture always comes before control, so the first input is already judged.
struct InputFreshness {
  // A queue on a bad Wi-Fi link adds a few hundred milliseconds; a stall adds seconds.
  static let late: UInt64 = 1_000_000_000
  // The two clocks drift apart by a few milliseconds a minute, so each minute the quickest becomes the quickest
  // fresh delay of that minute, which also follows a path that has become slower for good.
  private static let renewEvery: UInt64 = 60_000_000_000
  // How long after input of the viewer's own that may move focus a placement is taken for its doing: the look for it
  // comes 100 ms after, or up to 200 ms behind a look still waiting, and an app slow to answer adds to that. Worked
  // out, not measured.
  private static let movesWithin: UInt64 = 250_000_000
  // The modifiers' own keys, both sides', Caps Lock and Fn, which macOS numbers in a row.
  private static let modifierKeys = UInt16(kVK_RightCommand)...UInt16(kVK_Function)

  private var quickest: (delay: UInt64, at: UInt64)?
  private var quickestThisMinute: UInt64?
  // An unbroken run of late arrivals: when it began, and its quickest delay. A stall's backlog arrives at once, so a
  // run that goes on for longer than `late` is no backlog: the viewer's clock jumped, as it does when its Mac sleeps
  // and wakes, and the run's quickest delay becomes the usual one.
  private var lateRun: (since: UInt64, last: UInt64, quickest: UInt64)?
  // When a click, a shortcut or typing last came too late to be posted, since the last click in time: what was typed or
  // pressed before then was meant to come after it.
  private var lost: UInt64?
  // When input of the viewer's own that may move focus (``FocusLook``) was last posted, late or not.
  private var moved: UInt64?
  // The last placement that was such input's doing: all that is typed after it goes there, until focus is placed anew.
  private var own: UInt64?
  // The modifiers held here, by the last key posted or held, with which a character typed may be a shortcut.
  private var held: Modifiers = []

  /// Notes a frame acknowledgement, which says how long the lane takes without being posted.
  ///
  /// - Parameters:
  ///   - ack: The acknowledgement; its receive time is on the viewer's clock.
  ///   - arrived: When it arrived, in nanoseconds of this Mac's host time.
  mutating func heard(_ ack: FrameAck, arrived: UInt64) {
    _ = isLate(delay: arrived &- ack.received, at: arrived)
  }

  /// The viewer let go, so no modifier is held here any more, whether or not its let go is posted.
  mutating func letGo() {
    held = []
  }

  /// Whether a key that isn't posted is still held, for what goes after it to go with: a modifier's own going down,
  /// but Caps Lock's, which is always posted.
  ///
  /// - Parameter key: The key.
  /// - Returns: Whether it is.
  static func holds(_ key: Key) -> Bool {
    key.down && key.code != UInt16(kVK_CapsLock) && modifierKeys.contains(key.code)
  }

  /// Whether to post a message that arrived now.
  ///
  /// - Parameters:
  ///   - message: The message.
  ///   - arrived: When it arrived, in nanoseconds of this Mac's host time.
  ///   - placed: When focus here was last newly placed, in the same time; nil while it isn't followed.
  /// - Returns: False only for late input that neither lets go of anything nor is Caps Lock, but for typing that still
  ///   goes where it was typed for, and for what was typed or pressed before input dropped so came. A key it is false
  ///   for may still be held (``holds(_:)``).
  mutating func admits(_ message: InputMessage, arrived: UInt64, placed: UInt64?) -> Bool {
    // Asked of all that comes, before it may move focus again itself.
    if let placed, let moved, !Self.isBefore(placed, moved), Self.isBefore(placed, moved &+ Self.movesWithin) {
      own = placed
    }
    let goes = message.sent.map { goes(message, sent: $0, arrived: arrived, placed: placed) } ?? true
    if case .key(let key) = message, goes || Self.holds(key) {
      held = key.modifiers
    }
    if goes, FocusLook.after(message) != nil {
      moved = arrived
    }
    return goes
  }

  private mutating func goes(_ message: InputMessage, sent: UInt64, arrived: UInt64, placed: UInt64?) -> Bool {
    let late = isLate(delay: arrived &- sent, at: arrived)
    guard !message.releases else {
      return true
    }
    // When it would have come but for the stall.
    let due = sent &+ (quickest?.delay ?? .zero)
    let isAfterLoss = lost.map { !Self.isBefore(due, $0) } ?? true
    switch message {
    case .key(let key) where Self.holds(key):
      return !late && isAfterLoss
    case .key(let key) where key.code == UInt16(kVK_CapsLock):
      return true
    case .click:
      lost = late ? arrived : nil
      return !late
    case .text, .key, .paste, .systemAction, .open:
      guard !late || staysPut(message, due: due, placed: placed) else {
        lost = arrived
        return false
      }
      return isAfterLoss
    default:
      return !late
    }
  }

  // Whether late typing goes where it was typed for: nothing but the viewer's own input moved focus here since.
  private func staysPut(_ message: InputMessage, due: UInt64, placed: UInt64?) -> Bool {
    guard let placed, !message.mayMoveFocus(holding: held) else {
      return false
    }
    return placed == own || !Self.isBefore(due, placed)
  }

  // Times and delays are compared by their signed difference, which stays right when one wraps around zero.
  private static func isBefore(_ time: UInt64, _ other: UInt64) -> Bool {
    Int64(bitPattern: time &- other) < .zero
  }

  private mutating func isLate(delay: UInt64, at: UInt64) -> Bool {
    guard let quickest else {
      self.quickest = (delay, at)
      return false
    }
    let behind = Int64(bitPattern: delay &- quickest.delay)
    guard behind <= Int64(Self.late) else {
      return stillLate(delay: delay, at: at)
    }
    lateRun = nil
    if behind < 0 {
      self.quickest = (delay, at)
      quickestThisMinute = nil
    } else if at >= quickest.at + Self.renewEvery {
      self.quickest = (quickestThisMinute ?? delay, at)
      quickestThisMinute = nil
    } else if Int64(bitPattern: delay &- (quickestThisMinute ?? delay)) <= 0 {
      quickestThisMinute = delay
    }
    return false
  }

  private mutating func stillLate(delay: UInt64, at: UInt64) -> Bool {
    // A run is unbroken only while its arrivals keep coming: two lates more than `late` apart, as two stalls on a still
    // screen, are two runs, not one clock jump.
    guard let run = lateRun, at < run.last + Self.late else {
      lateRun = (at, at, delay)
      return true
    }
    let runQuickest = Int64(bitPattern: delay &- run.quickest) < 0 ? delay : run.quickest
    guard at >= run.since + Self.late else {
      lateRun = (run.since, at, runQuickest)
      return true
    }
    lateRun = nil
    quickest = (runQuickest, at)
    quickestThisMinute = nil
    return Int64(bitPattern: delay &- runQuickest) > Int64(Self.late)
  }
}
