import CoreGraphics

/// Where the picture's capture stands, as one value: whether it is finished, the stream it holds, whether one is
/// being made or is changing, what the stream leaves out, and whether its filter is being brought up to date.
/// `Picture` does the capture's work and, after each wait, asks this value whether what it waited for still holds.
///
/// The rule it keeps: a frame goes only from the stream held, under the halt count that stream was made under, so
/// nothing a stopped or replaced stream still delivers goes out; and those waiting on a window to be left out hear
/// what the stream leaves out as the capture found it, or that nothing runs.
struct StreamLife<Stream> {
  /// A stream with the number that tells it from every other the picture held.
  typealias Held = (id: UInt64, stream: Stream)

  /// Once finished, for good: a viewport that comes in after Stop never starts the picture again.
  private(set) var isFinished = false
  /// How many times the picture halted. What a stream delivers or reports counts only while this is what it was made
  /// under; a resize keeps it, so what is left out stays left out throughout.
  private(set) var halts: UInt32 = 0
  /// The stream that is the picture's, with the number that tells it from every other the picture held.
  private(set) var held: Held?
  private var made: UInt64 = 0
  /// How many starts and resizes began: one that waited while a newer one began gives way to it, and leaves the
  /// stream to it, as a resize of the same stream may have taken its place.
  private(set) var begun: UInt64 = 0
  // Starts under way: a stream that is being made counts as running, with nothing left out yet.
  private var starts = 0
  // The streams whose start or resize hasn't returned: a start that a newer one replaced may still be among them.
  private var changing: Set<UInt64> = []
  /// The windows the stream's filter leaves out, as the capture found them: none until a new stream has taken its
  /// first filter.
  private(set) var leftOut: Set<CGWindowID> = []
  /// Whether the picture stopped, or didn't start, because a window that must reach no viewer couldn't be left out:
  /// it may run again once none of the windows it stopped over is left.
  private(set) var stoppedForWindow = false
  /// A filter update running, and whether one is owed: the set changed since it was read, or applying it failed
  /// while the stream changed.
  private(set) var updating = false
  private(set) var owesUpdate = false
  /// How many times the windows to leave out changed, as the picture heard them.
  private(set) var changesHeard = 0

  /// What the picture leaves out now, for those waiting on a window: nil while no stream runs and none starts, as
  /// nothing of it can go then.
  var told: Set<CGWindowID>? {
    held == nil && starts == 0 ? nil : leftOut
  }

  /// While the stream held waits for its start or its resize: a filter change then is applied as that settles. A
  /// replaced stream still starting doesn't count, as it never settles.
  var isChanging: Bool {
    held.map { changing.contains($0.id) } ?? false
  }

  /// Whether this stream is still the picture's.
  ///
  /// - Parameter id: The number ``opened(_:)`` gave it.
  /// - Returns: False once it was let go or another took its place.
  func holds(_ id: UInt64) -> Bool {
    held?.id == id
  }

  /// The picture halts and lets its stream go: nothing captured so far goes out, as it may hold what the picture had
  /// to leave out.
  ///
  /// - Returns: The stream to stop, with its number.
  mutating func stop() -> Held? {
    halts &+= 1
    defer { held = nil }
    return held
  }

  /// The picture is finished: nothing starts again.
  ///
  /// - Returns: The stream to stop, with its number.
  mutating func finish() -> Held? {
    isFinished = true
    return stop()
  }

  /// A new stream is about to be made. From before the old one stops until ``startEnded(missedGone:)``, one counts
  /// as running with nothing left out: nobody waiting on a window is answered by a stream that hasn't left it out, nor
  /// kept waiting on one that never ran. Why an earlier start stopped is this one's to find again: one that fails for
  /// another reason never starts the picture again.
  ///
  /// - Returns: The old stream, to stop, with its number.
  mutating func startBegan() -> Held? {
    begun += 1
    starts += 1
    leftOut = []
    stoppedForWindow = false
    return stop()
  }

  /// The start that began is over, whether its stream runs or not. A picture that stopped over a window which must
  /// reach no viewer may run again once none is left, which a window let back while this start was under way waited
  /// for.
  ///
  /// - Parameter missedGone: Whether none of the windows the picture stopped over must still reach no viewer.
  /// - Returns: Whether the picture may run again.
  mutating func startEnded(missedGone: Bool) -> Bool {
    starts -= 1
    return mayRestart(missedGone: missedGone)
  }

  /// The capture didn't list a window that must reach no viewer, so no stream was made that might show it.
  mutating func missedWindow() {
    stoppedForWindow = true
  }

  /// A stream was made and is about to start: it is the picture's from now.
  ///
  /// - Parameter stream: The stream.
  /// - Returns: The number that tells it from every other.
  mutating func opened(_ stream: Stream) -> UInt64 {
    made += 1
    held = (made, stream)
    changing.insert(made)
    return made
  }

  /// A stream's start returned. One that failed, was finished meanwhile or was given up by a filter that couldn't be
  /// set doesn't run: if it is still the picture's it is let go, and the picture halts; if not, whatever took its
  /// place let it go already.
  ///
  /// - Parameters:
  ///   - id: The stream.
  ///   - succeeded: Whether it started.
  /// - Returns: Whether it runs as the picture's, and the stream to stop when it doesn't.
  mutating func startReturned(_ id: UInt64, succeeded: Bool) -> (runs: Bool, stopping: Held?) {
    guard changeReturned(id, succeeded: succeeded) else {
      return (false, holds(id) ? stop() : nil)
    }
    return (true, nil)
  }

  /// A stream starts to change size in place.
  ///
  /// - Parameter id: The stream.
  /// - Returns: The count of starts and resizes begun, this one too.
  mutating func resizeBegan(_ id: UInt64) -> UInt64 {
    begun += 1
    changing.insert(id)
    return begun
  }

  /// A stream's change of size returned.
  ///
  /// - Parameters:
  ///   - id: The stream.
  ///   - succeeded: Whether it took the size.
  /// - Returns: Whether it goes on as the picture's at that size.
  mutating func resizeReturned(_ id: UInt64, succeeded: Bool) -> Bool {
    changeReturned(id, succeeded: succeeded)
  }

  private mutating func changeReturned(_ id: UInt64, succeeded: Bool) -> Bool {
    changing.remove(id)
    return succeeded && !isFinished && holds(id)
  }

  /// A stream took a filter. Said only for the stream still held: one replaced meanwhile says nothing for its
  /// successor.
  ///
  /// - Parameters:
  ///   - found: The windows the filter leaves out, as the capture found them.
  ///   - id: The stream that took it.
  mutating func tookFilter(_ found: Set<CGWindowID>, on id: UInt64) {
    if holds(id) {
      leftOut = found
    }
  }

  /// A stream started and settled: its frames go from now.
  mutating func runs() {
    stoppedForWindow = false
  }

  /// The windows to leave out changed, or one came to be required. A picture that stopped over a window which must
  /// reach no viewer may run again once none is left; and the filter is owed an update, which starts now unless one
  /// runs, which then applies the newest set before it stops, or a stream is changing, which applies it as it settles.
  ///
  /// - Parameter missedGone: Whether none of the windows the picture stopped over must still reach no viewer.
  /// - Returns: Whether the picture may run again, and whether an update starts now.
  mutating func windowsChanged(missedGone: Bool) -> (restarts: Bool, updates: Bool) {
    let restarts = mayRestart(missedGone: missedGone)
    changesHeard += 1
    owesUpdate = true
    let updates = !updating && !isChanging
    updating = updating || updates
    return (restarts, updates)
  }

  // Whether a picture that stopped over a window may run again now: nothing runs or starts, and none of the windows it
  // stopped over must still reach no viewer, though others may. Said once.
  private mutating func mayRestart(missedGone: Bool) -> Bool {
    let restarts = stoppedForWindow && held == nil && starts == 0 && missedGone
    if restarts {
      stoppedForWindow = false
    }
    return restarts
  }

  /// Takes what the update running owes, if anything: the newest set is then read and applied.
  ///
  /// - Returns: Whether there is a set to apply.
  mutating func takeOwed() -> Bool {
    defer { owesUpdate = false }
    return owesUpdate
  }

  /// The update running ended. One that wasn't applied stays owed while the stream it ran for is still held, so a
  /// resize under way applies it as it settles, and a window to be left out is never left in by a failure that came at
  /// the wrong moment. A stream that replaced it read the windows itself as it started, and owes only what changed
  /// since. One that gave up over a window which must reach no viewer, while that window went, may run the picture
  /// again, as nothing else is left to.
  ///
  /// - Parameters:
  ///   - applied: Whether the newest set was applied.
  ///   - id: The stream the update ran for.
  ///   - missedGone: Whether none of the windows the picture stopped over must still reach no viewer.
  /// - Returns: Whether the picture may run again.
  mutating func updateEnded(applied: Bool, for id: UInt64?, missedGone: Bool) -> Bool {
    updating = false
    guard !applied else {
      return false
    }
    owesUpdate = held != nil && (owesUpdate || held?.id == id)
    return mayRestart(missedGone: missedGone)
  }

  /// An update that ended unapplied, as the stream it ran for was replaced, goes on for the stream that replaced it
  /// when that one settled meanwhile: no start or resize is left to apply what is owed, and nothing else would.
  ///
  /// - Parameter id: The stream the update ran for.
  /// - Returns: Whether the update goes on, running from now.
  mutating func takesOver(from id: UInt64?) -> Bool {
    let goes = owesUpdate && !updating && !isChanging && held.map { $0.id != id } == true
    updating = updating || goes
    return goes
  }

  /// A filter the stream didn't answer in time retired it: the stream stops, and the update that ran for it ends,
  /// owing nothing, as the stream after it starts from a listing of its own.
  ///
  /// - Returns: The stream to stop, with its number.
  mutating func retire() -> Held? {
    updating = false
    owesUpdate = false
    return gaveUp(missedWindow: false)
  }

  /// The filter couldn't be brought up to date, so the picture stops rather than show what it must leave out.
  ///
  /// - Parameter missedWindow: Whether a window that must reach no viewer was never found, rather than a stream that
  ///   took no filter.
  /// - Returns: The stream to stop, with its number.
  mutating func gaveUp(missedWindow: Bool) -> Held? {
    stoppedForWindow = missedWindow
    return stop()
  }
}
