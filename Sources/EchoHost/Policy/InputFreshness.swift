import Carbon.HIToolbox
import EchoWire

/// Tells input that waited out a stall from input sent now. The two Macs' clocks differ, so an arrival's delay (its
/// arrival here minus its send time there) means something only against the quickest delay seen: input that arrives
/// more than a second behind that waited somewhere, and the person has moved on, so a click or a shortcut posted now
/// would act on whatever is in front by then. Typing is still posted then, but only where nothing but its own Esc, Tab
/// and Return moved focus here since it was typed, so it lands where it was meant to. Once any of them was dropped, so
/// is all that was typed or pressed before it came, late or not, as it was meant to come after, until a click in time
/// says again where it goes. Letting go of a key or a button, or ending a scroll, is always posted, so nothing stays
/// down, and so is a modifier's own key going down, so the next key goes with it. Frame acknowledgements set the
/// quickest delay too: they ride the same lane from the same clock, and a picture always comes before control, so the
/// first input is already judged.
struct InputFreshness {
  // A queue on a bad Wi-Fi link adds a few hundred milliseconds; a stall adds seconds.
  static let late: UInt64 = 1_000_000_000
  // The two clocks drift apart by a few milliseconds a minute, so each minute the quickest becomes the quickest
  // fresh delay of that minute, which also follows a path that has become slower for good.
  private static let renewEvery: UInt64 = 60_000_000_000
  // The modifiers' own keys, both sides', Caps Lock and Fn, which macOS numbers in a row.
  private static let modifierKeys = UInt16(kVK_RightCommand)...UInt16(kVK_Function)

  private var quickest: (delay: UInt64, at: UInt64)?
  private var quickestThisMinute: UInt64?
  // An unbroken run of late arrivals: when it began, and its quickest delay. A stall's backlog arrives at once, so a
  // run that goes on for longer than `late` is no backlog: the viewer's clock jumped, as it does when its Mac sleeps
  // and wakes, and the run's quickest delay becomes the usual one. `placed` is when focus was placed where its typing
  // last went, and `moves` how many of its own Esc, Tab and Return may have moved it since.
  private var lateRun: (since: UInt64, last: UInt64, quickest: UInt64, placed: UInt64?, moves: Int)?
  // When a click, a shortcut or typing last came too late to be posted, since the last click in time: what was typed or
  // pressed before then was meant to come after it.
  private var lost: UInt64?
  // The modifiers held here, by the last key posted, with which a character typed may be a shortcut.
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

  /// Whether to post a message that arrived now.
  ///
  /// - Parameters:
  ///   - message: The message.
  ///   - arrived: When it arrived, in nanoseconds of this Mac's host time.
  ///   - placed: When focus here was last newly placed, in the same time; nil while it isn't followed.
  /// - Returns: False only for late input that neither lets go of anything nor is a modifier's own key, but for typing
  ///   that still goes where it was typed for, and for what was typed or pressed before input dropped so came.
  mutating func admits(_ message: InputMessage, arrived: UInt64, placed: UInt64?) -> Bool {
    let goes = message.sent.map { goes(message, sent: $0, arrived: arrived, placed: placed) } ?? true
    if goes, case .key(let key) = message {
      held = key.modifiers
    }
    return goes
  }

  private mutating func goes(_ message: InputMessage, sent: UInt64, arrived: UInt64, placed: UInt64?) -> Bool {
    let late = isLate(delay: arrived &- sent, at: arrived)
    guard !message.releases else {
      return true
    }
    switch message {
    case .key(let key) where Self.modifierKeys.contains(key.code):
      return true
    case .click:
      lost = late ? arrived : nil
      return !late
    case .text, .key, .paste, .systemAction:
      // When it would have come but for the stall.
      let due = sent &+ (quickest?.delay ?? .zero)
      guard !late || staysPut(message, due: due, placed: placed) else {
        lost = arrived
        return false
      }
      let goes = lost.map { !Self.isBefore(due, $0) } ?? true
      if goes, FocusLook.after(message) != nil {
        lateRun?.moves += 1
      }
      return goes
    default:
      return !late
    }
  }

  // Whether late typing goes where it was typed for: nothing but the run's own Esc, Tab and Return moved focus here
  // since. What moved it isn't known here, so each of those is let one move, and any more is taken for someone else's.
  private mutating func staysPut(_ message: InputMessage, due: UInt64, placed: UInt64?) -> Bool {
    guard let placed, !message.mayMoveFocus(holding: held) else {
      return false
    }
    if placed != lateRun?.placed {
      let own = (lateRun?.moves ?? 0) > 0
      guard own || !Self.isBefore(due, placed) else {
        return false
      }
      lateRun?.placed = placed
      lateRun?.moves -= own ? 1 : 0
    }
    return true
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
      lateRun = (at, at, delay, nil, 0)
      return true
    }
    let runQuickest = Int64(bitPattern: delay &- run.quickest) < 0 ? delay : run.quickest
    guard at >= run.since + Self.late else {
      lateRun = (run.since, at, runQuickest, run.placed, run.moves)
      return true
    }
    lateRun = nil
    quickest = (runQuickest, at)
    quickestThisMinute = nil
    return Int64(bitPattern: delay &- runQuickest) > Int64(Self.late)
  }
}
