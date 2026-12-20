import CoreGraphics
import EchoLink
import EchoWire
import Foundation
import Synchronization

@testable import EchoHost

/// Input that is recorded instead of posted, and a lock the test turns.
final class FakeHands: Sendable {
  let posted = Mutex<[InputMessage]>([])
  let shown = Mutex<[UInt32]>([])
  /// The place of each display shown, in turn.
  let places = Mutex<[UInt32]>([])
  let finished = Mutex(false)
  let allowed: Mutex<Bool>
  /// Answers to whether Echo may post here, each used once in turn before `allowed` answers.
  let answers = Mutex<[Bool]>([])
  /// What each look at the clipboard finds, in turn; nothing once used up. Files or a picture wait for a look that
  /// takes them.
  let copies = Mutex<[ClipboardCopy?]>([])
  /// How many times the clipboard was looked at.
  let looks = Mutex(0)
  /// The clipboard's change count, which a test moves on as it makes a copy.
  let clipboardCount = Mutex(0)
  /// A clipboard read in place of `copies` and `clipboardCount` when given, as a real one over a pasteboard of the
  /// test's own.
  let reads = Mutex<(count: @Sendable () async -> Int, copied: @Sendable () async -> ClipboardCopy?)?>(nil)
  /// Whether a look at the clipboard waits for ``letRead()``, as a read macOS is slow to give, and the looks waiting.
  let readsHeld = Mutex<(on: Bool, waiting: [CheckedContinuation<Void, Never>])>((false, []))
  /// Runs as what is on the clipboard now is taken as seen, once `copies` is emptied.
  let skipping = Mutex<(@Sendable () -> Void)?>(nil)
  /// How many times files or a picture were handed back to go again.
  let handedBack = Mutex(0)
  /// The files each posted drop carried, in turn.
  let drops = Mutex<[[URL]]>([])
  /// Whether the place under a posted drop takes it.
  let takesDrops = Mutex(false)
  /// What each paste put on the clipboard and pasted, in turn.
  let pasted = Mutex<[ClipboardFiles]>([])
  /// How many pastes took their turn with the input, pasted or not.
  let pasteTurns = Mutex(0)
  /// Whether the clipboard takes what is pasted.
  let takesPastes = Mutex(true)
  /// Whether a paste waits for ``letPastes()`` before its turn, as one behind input the poster is still posting does,
  /// and those waiting.
  let pastesHeld = Mutex<(on: Bool, waiting: [CheckedContinuation<Void, Never>])>((false, []))
  /// What the drag pasteboard names now: a drag the test begins changes its count.
  let drag = Mutex(DragLook.Named(count: 0, files: [], promises: 0))
  /// The primary presses posted, counted in turn; the one posted and still held; and whether presses are refused, as
  /// the poster refuses one aimed at a place gone.
  let press = Mutex((taken: 0, held: HeldPress?.none, refuses: false))
  /// Run once, at the next look at what the drag pasteboard names, then forgotten.
  let atNextLook = Mutex<(@Sendable () -> Void)?>(nil)
  /// How many times the drag pasteboard's count was read, as a press noted it.
  let dragCounts = Mutex(0)
  /// The pointer's shape there now, and how many times it was read.
  let shape = Mutex((now: PointerShape.arrow, reads: 0))
  /// Each display the focus was followed on, nil where it stopped.
  let following = Mutex<[UInt32?]>([])
  /// Each look at the focus followed.
  let focusLooks = Mutex<[FocusLook]>([])
  /// Runs as a look at the focus reaches the main actor, before it asks whether it still goes.
  let lookHop = Mutex<@Sendable () -> Void>({})
  /// How a held key repeats there now, and how many times it was read.
  let repeating = Mutex((now: KeyRepeatPace.standard, reads: 0))
  private let readsShape: Bool
  private let readsRepeat: Bool
  private let report: AsyncStream<LockNotice>.Continuation
  private let locks: AsyncStream<LockNotice>
  /// The newest notice of the lock told, as posting would number it.
  let told = Mutex(LockNotice.none)
  private let focused: AsyncStream<Focus>.Continuation
  private let focuses: AsyncStream<Focus>
  private let refused: AsyncStream<SystemAction>.Continuation
  private let refusals: AsyncStream<SystemAction>
  private let exited: AsyncStream<HeldPress?>.Continuation
  private let exits: AsyncStream<HeldPress?>
  private let lidChanged: AsyncStream<Bool>.Continuation
  private let lids: AsyncStream<Bool>
  /// Whether the screen is locked, and how many times it locked, as the poster would know them at once.
  let lockState = Mutex((locked: false, locks: 0))
  /// Runs once, just after the next message is posted, as a lock or an unlock that comes right behind it.
  let afterPost = Mutex<(@Sendable () -> Void)?>(nil)
  /// Each time the session told posting whether the viewer's password reaches the lock screen, in turn.
  let unlocking = Mutex<[Bool]>([])
  /// How many times letting go began.
  let finishing = Mutex(0)
  /// How many times the posting stopped watching for good, after its session.
  let cleanups = Mutex(0)
  /// Whether the focus is watched: followed on a display and not stopped since, by a follow of none or for good.
  let watchesFocus = Mutex(false)
  // Following waits until `letFollow()` while held, as a follow still on its way to the main actor does.
  private let followsHeld = Mutex<(on: Bool, waiting: [CheckedContinuation<Void, Never>])>((false, []))
  // A wait for the input queued so far to have gone waits until `letQueueGo()` while held, as a drop ahead does.
  private let queueHeld = Mutex<(on: Bool, waiting: [CheckedContinuation<Void, Never>])>((false, []))
  /// How many times the input queued was cut, and how many times letting go had begun at the first.
  let cuts = Mutex((count: 0, finishingAtFirst: Int?.none))
  /// Run as the input queued is cut, as the cut happens.
  let cutting = Mutex<(@Sendable () -> Void)?>(nil)
  // Letting go waits until `letFinish()` while held, as a poster with orders still queued does.
  private let held: Mutex<(on: Bool, waiting: [CheckedContinuation<Void, Never>])>

  /// Hands that may post, or not, whose letting go waits for ``letFinish()`` when `holdsFinish`, and whose pointer's
  /// shape is read only when `readsShape`, and key repeat only when `readsRepeat`.
  init(allowed: Bool = true, holdsFinish: Bool = false, readsShape: Bool = false, readsRepeat: Bool = false) {
    self.allowed = Mutex(allowed)
    self.readsShape = readsShape
    self.readsRepeat = readsRepeat
    held = Mutex((holdsFinish, []))
    (locks, report) = AsyncStream.makeStream()
    (focuses, focused) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
    (refusals, refused) = AsyncStream.makeStream()
    (exits, exited) = AsyncStream.makeStream()
    (lids, lidChanged) = AsyncStream.makeStream()
    // Open, as a Mac's lid watch tells at once.
    lidChanged.yield(false)
  }

  /// How many pastes wait, held, for ``letPastes()``.
  var waitingPastes: Int {
    pastesHeld.withLock { $0.waiting.count }
  }

  /// Lets every paste waiting, and any later, take its turn.
  func letPastes() {
    let waiting = pastesHeld.withLock { held in
      held.on = false
      defer { held.waiting = [] }
      return held.waiting
    }
    for continuation in waiting {
      continuation.resume()
    }
  }

  /// How many lettings go wait, held, for ``letFinish()``.
  var waitingFinishes: Int {
    held.withLock { $0.waiting.count }
  }

  /// Lets every letting go after now finish at once, while one already waiting stays held until ``letFinish()``.
  func passLaterFinishes() {
    held.withLock { $0.on = false }
  }

  /// Lets every letting go waiting, and any later, finish.
  func letFinish() {
    let waiting = held.withLock { held in
      held.on = false
      defer { held.waiting = [] }
      return held.waiting
    }
    for continuation in waiting {
      continuation.resume()
    }
  }

  var posting: Posting {
    Posting(
      post: { message in
        self.posted.withLock { $0.append(message) }
        // The drag pasteboard's count is read as a press goes down and as a move first drags it, and an exit is handed
        // on with the press held, in turn, as the poster does.
        let count = Self.isPress(message) || self.dragsFirst(message) ? self.dragCount() : 0
        let exit = self.press.withLock { press -> HeldPress?? in
          switch message {
          case .click(let click) where click.button == Click.primary && click.down:
            press.taken += 1
            press.held = press.refuses ? nil : HeldPress(number: press.taken, count: count)
          case .pointer(let pointer) where pointer.buttons.contains(.left) && press.held?.dragged == false:
            if press.held?.count == count {
              press.held?.dragged = true
            } else {
              press.held = nil
            }
          case .click(let click) where click.button == Click.primary:
            press.held = nil
          case .letGo:
            press.held = nil
          case .draggedOut:
            return .some(press.held)
          default:
            break
          }
          return nil
        }
        if let exit {
          self.exited.yield(exit)
        }
        let lock = self.lockState.withLock { $0 }
        self.afterPost.withLock { hop in
          defer { hop = nil }
          return hop
        }?()
        return lock
      },
      show: { display, place in
        self.shown.withLock { $0.append(display) }
        self.places.withLock { $0.append(place) }
      },
      mayControl: {
        self.answers.withLock { $0.isEmpty ? nil : $0.removeFirst() } ?? self.allowed.withLock { $0 }
      },
      point: { x, y in CGPoint(x: Double(x), y: Double(y)) },
      drop: { files, _ in
        self.drops.withLock { $0.append(files) }
        return self.takesDrops.withLock { $0 }
      },
      copied: {
        self.looks.withLock { $0 += 1 }
        if let reads = self.reads.withLock({ $0 }) {
          return await reads.copied()
        }
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
          let goes = self.readsHeld.withLock { held in
            guard held.on else {
              return true
            }
            held.waiting.append(continuation)
            return false
          }
          if goes {
            continuation.resume()
          }
        }
        return self.copies.withLock { $0.isEmpty ? nil : $0.removeFirst() }
      },
      again: { self.handedBack.withLock { $0 += 1 } },
      copyCount: {
        guard let reads = self.reads.withLock({ $0 }) else {
          return self.clipboardCount.withLock { $0 }
        }
        return await reads.count()
      },
      skipCopies: {
        self.copies.withLock { $0 = [] }
        self.skipping.withLock { $0 }?()
      },
      paste: { pasted, goes in
        self.pasteTurns.withLock { $0 += 1 }
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
          let goes = self.pastesHeld.withLock { held in
            guard held.on else {
              return true
            }
            held.waiting.append(continuation)
            return false
          }
          if goes {
            continuation.resume()
          }
        }
        guard goes() else {
          return .cancelled
        }
        guard let files = pasted() else {
          return .couldntWrite
        }
        // Asked again as it is written, as the clipboard asks.
        guard goes() else {
          return .cancelled
        }
        guard self.takesPastes.withLock({ $0 }) else {
          return .couldntWrite
        }
        self.pasted.withLock { $0.append(files) }
        return nil
      },
      drags: DragLook(
        count: { self.dragCount() },
        named: {
          let look = self.atNextLook.withLock { look in
            defer { look = nil }
            return look
          }
          look?()
          return self.drag.withLock { $0 }
        }
      ),
      locks: locks,
      pointerShape: readsShape ? readShape : nil,
      keyRepeat: readsRepeat ? readRepeat : nil,
      follow: { display, _ in
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
          let goes = self.followsHeld.withLock { held in
            guard held.on else {
              return true
            }
            held.waiting.append(continuation)
            return false
          }
          if goes {
            continuation.resume()
          }
        }
        self.following.withLock { $0.append(display) }
        self.watchesFocus.withLock { $0 = display != nil }
      },
      look: { look, goes in
        self.lookHop.withLock { $0 }()
        if goes() {
          self.focusLooks.withLock { $0.append(look) }
        }
      },
      settled: {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
          let goes = self.queueHeld.withLock { held in
            guard held.on else {
              return true
            }
            held.waiting.append(continuation)
            return false
          }
          if goes {
            continuation.resume()
          }
        }
      },
      focuses: focuses,
      refusals: refusals,
      pressed: { self.press.withLock { $0.held } },
      exits: exits,
      lockState: { self.lockState.withLock { $0 } },
      lockNotice: { self.told.withLock { $0 } },
      unlocks: { allowed in self.unlocking.withLock { $0.append(allowed) } },
      lids: lids,
      cut: {
        let finishing = self.finishing.withLock { $0 }
        self.cuts.withLock { cuts in
          cuts.count += 1
          cuts.finishingAtFirst = cuts.finishingAtFirst ?? finishing
        }
        self.cutting.withLock { $0 }?()
      },
      release: {
        self.finishing.withLock { $0 += 1 }
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
          let goes = self.held.withLock { held in
            guard held.on else {
              return true
            }
            held.waiting.append(continuation)
            return false
          }
          if goes {
            continuation.resume()
          }
        }
        self.finished.withLock { $0 = true }
      },
      finish: {
        self.cleanups.withLock { $0 += 1 }
        self.watchesFocus.withLock { $0 = false }
        self.report.finish()
        self.exited.finish()
      }
    )
  }

  // The drag pasteboard's count now, counting the read.
  @Sendable private func dragCount() -> Int {
    dragCounts.withLock { $0 += 1 }
    return drag.withLock { $0.count }
  }

  // Whether a message is the first move dragging the press held.
  private func dragsFirst(_ message: InputMessage) -> Bool {
    guard case .pointer(let pointer) = message, pointer.buttons.contains(.left) else {
      return false
    }
    return press.withLock { $0.held?.dragged == false }
  }

  // Whether a message is the primary button going down.
  private static func isPress(_ message: InputMessage) -> Bool {
    guard case .click(let click) = message else {
      return false
    }
    return click.button == Click.primary && click.down
  }

  /// Lets go of the press held, as the poster does itself as the display shown changes.
  func letGoOfPress() {
    press.withLock { $0.held = nil }
  }

  /// Holds every follow of the focus from now until ``letFollow()``.
  func holdFollows() {
    followsHeld.withLock { $0.on = true }
  }

  /// Lets every follow of the focus waiting, and any later, go on.
  func letFollow() {
    let waiting = followsHeld.withLock { held in
      held.on = false
      defer { held.waiting = [] }
      return held.waiting
    }
    for continuation in waiting {
      continuation.resume()
    }
  }

  /// Holds the input queued from now until ``letQueueGo()``, as a drop ahead of it does.
  func holdQueue() {
    queueHeld.withLock { $0.on = true }
  }

  /// How many waits for the input queued to have gone are waiting.
  var queueWaits: Int {
    queueHeld.withLock { $0.waiting.count }
  }

  /// Lets the input queued go, and every wait for it, and any later, go on.
  func letQueueGo() {
    let waiting = queueHeld.withLock { held in
      held.on = false
      defer { held.waiting = [] }
      return held.waiting
    }
    for continuation in waiting {
      continuation.resume()
    }
  }

  /// Lets every look at the clipboard waiting, and any later, finish.
  func letRead() {
    let waiting = readsHeld.withLock { held in
      held.on = false
      defer { held.waiting = [] }
      return held.waiting
    }
    for continuation in waiting {
      continuation.resume()
    }
  }

  /// The lid closes with nothing keeping the Mac awake, or no longer is.
  func lid(_ closed: Bool) {
    lidChanged.yield(closed)
  }

  func lock(_ locked: Bool, atLockScreen: Bool = false) {
    lockState.withLock { state in
      state.locks += locked && !state.locked ? 1 : 0
      state.locked = locked
    }
    told.withLock { told in
      told = LockNotice(locked: locked, number: told.number + 1, atLockScreen: locked && atLockScreen)
      report.yield(told)
    }
  }

  @Sendable private func readShape() -> PointerShape {
    shape.withLock { shape in
      shape.reads += 1
      return shape.now
    }
  }

  @Sendable private func readRepeat() -> KeyRepeatPace {
    repeating.withLock { repeating in
      repeating.reads += 1
      return repeating.now
    }
  }

  /// Refuses a system action, as the poster does one it couldn't carry out.
  func refuse(_ action: SystemAction) {
    refused.yield(action)
  }

  /// Tells a focus, as Accessibility would, only while it is followed.
  func focus(_ focus: Focus) {
    if following.withLock({ $0.last ?? nil }) != nil {
      focused.yield(focus)
    }
  }
}
