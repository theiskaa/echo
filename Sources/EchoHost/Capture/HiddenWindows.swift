import Synchronization

/// The windows of this app that the shared Mac's picture leaves out: those showing another Mac's screen, so a viewer
/// never sees a third Mac through this one, and the picture never shows itself, and the sheet with the code an
/// iPhone or iPad scans to pair, so no viewer reads it. Echo's other windows, the banner and the prompt, are in the
/// picture, so the viewer sees why its clicks there don't land.
public final class HiddenWindows: Sendable {
  private struct State {
    var numbers: Set<UInt32> = []
    // The windows whose leaving out was waited on: what they show must reach no viewer, so a stream that can't leave
    // one out stops, until the window is let back.
    var required: Set<UInt32> = []
    var watchers: [UInt64: @Sendable () -> Void] = [:]
    // What each picture whose stream runs or starts leaves out now, by its watcher's token.
    var leftOut: [UInt64: Set<UInt32>] = [:]
    // Counts each change of the set; when each window was last hidden, by that count; and when each picture last read
    // the set for a filter. A picture leaves a window out only by a filter read after the window was last hidden.
    var revision: UInt64 = 0
    var hiddenAt: [UInt32: UInt64] = [:]
    var read: [UInt64: UInt64] = [:]
    var waiting: [UInt64: (number: UInt32, answer: CheckedContinuation<Bool, Never>)] = [:]
    var next: UInt64 = 0

    // Those waiting on a window every picture now leaves out, taken off the list.
    mutating func leftOutNow() -> [CheckedContinuation<Bool, Never>] {
      let leftOut = leftOut
      return take { number in leftOut.values.allSatisfy { $0.contains(number) } }
    }

    mutating func take(_ matches: (UInt32) -> Bool) -> [CheckedContinuation<Bool, Never>] {
      let taken = waiting.filter { matches($0.value.number) }
      for id in taken.keys {
        waiting[id] = nil
      }
      return taken.values.map(\.answer)
    }
  }

  /// How long a wait for a window to be left out lasts. Not measured: listing the windows and changing a stream's
  /// filter take a fraction of a second, so this only bounds a capture that never answers.
  static let longestWait = Duration.seconds(3)

  private let state = Mutex(State())
  private let pause: @Sendable (Duration) async throws -> Void

  /// Creates an empty set.
  public convenience init() {
    self.init(pause: { try await Task.sleep(for: $0) })
  }

  init(pause: @escaping @Sendable (Duration) async throws -> Void) {
    self.pause = pause
  }

  /// Leaves a window out of the picture from now on.
  ///
  /// A window hidden as required is required in the same step, before any listing read after can let it back: from
  /// then until ``unhide(_:)`` no filter that misses it is given to a stream that leaves it out, and a stream that
  /// can't leave it out stops, as ``whenLeftOut(_:)`` says. One hidden otherwise is left out as listings find it.
  ///
  /// - Parameters:
  ///   - number: Its window number.
  ///   - required: Whether what it shows must reach no viewer.
  public func hide(_ number: Int, required: Bool = false) {
    let number = UInt32(truncatingIfNeeded: number)
    change { state in
      let newlyRequired = required && state.required.insert(number).inserted
      // One hidden already and required now is looked at again by every picture, as a wait for it would have them.
      guard state.numbers.insert(number).inserted else {
        return newlyRequired
      }
      state.revision += 1
      state.hiddenAt[number] = state.revision
      for token in state.leftOut.keys {
        state.leftOut[token]?.remove(number)
      }
      return true
    }
  }

  /// Stops leaving a window out, as it closes; it is required no longer, and a wait for it is answered no. No picture
  /// counts as leaving it out from now, as the filter that lets it back is on its way: one hidden again is waited on
  /// until a filter read after that leaves it out.
  ///
  /// - Parameter number: Its window number.
  public func unhide(_ number: Int) {
    let number = UInt32(truncatingIfNeeded: number)
    let waiting = state.withLock { state in
      state.required.remove(number)
      for token in state.leftOut.keys {
        state.leftOut[token]?.remove(number)
      }
      return state.take { $0 == number }
    }
    for answer in waiting {
      answer.resume(returning: false)
    }
    change { state in
      guard state.numbers.remove(number) != nil else {
        return false
      }
      state.revision += 1
      state.hiddenAt[number] = nil
      return true
    }
  }

  /// Waits until every picture running has left a window out, and says whether what is drawn in it from then on
  /// reaches no viewer. Only on true may the window show what no viewer may see.
  ///
  /// From this call until ``unhide(_:)`` the window is required: a stream that can't leave it out stops rather than
  /// send a frame that may hold it, and a picture that starts later never runs without leaving it out. So the answer
  /// is true at once when no picture runs.
  ///
  /// - Parameter number: Its window number, left out with ``hide(_:)`` before.
  /// - Returns: False when the window isn't left out, the wait took too long, or its task was cancelled.
  public func whenLeftOut(_ number: Int) async -> Bool {
    let number = UInt32(truncatingIfNeeded: number)
    let (id, behind) = state.withLock { state -> (UInt64?, [@Sendable () -> Void]) in
      guard state.numbers.contains(number) else {
        return (nil, [])
      }
      state.required.insert(number)
      state.next += 1
      // A picture that took its filter before the window was required, without finding it, takes it again.
      let behind = state.leftOut.filter { !$0.value.contains(number) }
      return (state.next, behind.keys.compactMap { state.watchers[$0] })
    }
    guard let id else {
      return false
    }
    for changed in behind {
      changed()
    }
    let pause = pause
    return await withTaskGroup(of: Bool.self) { group in
      group.addTask { await self.answer(id, for: number) }
      group.addTask {
        try? await pause(Self.longestWait)
        return false
      }
      let first = await group.next() ?? false
      group.cancelAll()
      return first
    }
  }

  private func answer(_ id: UInt64, for number: UInt32) async -> Bool {
    await withTaskCancellationHandler {
      await withCheckedContinuation { answer in
        let now = state.withLock { state -> (answers: [CheckedContinuation<Bool, Never>], leftOut: Bool) in
          guard !Task.isCancelled, state.numbers.contains(number) else {
            return ([answer], false)
          }
          state.waiting[id] = (number, answer)
          return (state.leftOutNow(), true)
        }
        for answer in now.answers {
          answer.resume(returning: now.leftOut)
        }
      }
    } onCancel: {
      let waiter = state.withLock { $0.waiting.removeValue(forKey: id) }
      waiter?.answer.resume(returning: false)
    }
  }

  /// The windows that must reach no viewer now.
  var required: Set<UInt32> {
    state.withLock { $0.required }
  }

  /// How many wait on a window now.
  var waiting: Int {
    state.withLock { $0.waiting.count }
  }

  /// Whether a stream that leaves these windows out may run: only when every window waited on is among them.
  ///
  /// - Parameter found: The windows the capture found among those asked for, which the stream leaves out.
  /// - Returns: Whether nothing that must reach no viewer would show.
  func allows(_ found: Set<UInt32>) -> Bool {
    state.withLock { $0.required.isSubset(of: found) }
  }

  /// Whether a filter that leaves these windows out keeps out every window waited on that a stream leaves out now.
  ///
  /// - Parameters:
  ///   - found: The windows the filter would leave out.
  ///   - leftOut: The windows the stream leaves out now.
  /// - Returns: Whether no window kept out now would show.
  func keeps(_ found: Set<UInt32>, from leftOut: Set<UInt32>) -> Bool {
    let required = state.withLock { $0.required }
    return required.intersection(leftOut)
      .isSubset(of: found)
  }

  /// What a picture leaves out now, said by the picture as its stream takes each set: the windows the capture found
  /// among those asked for, not the ones asked for. Nil once none of its streams runs or starts, so nothing of it
  /// can go.
  ///
  /// - Parameters:
  ///   - numbers: The windows its stream leaves out.
  ///   - token: What ``watch(_:)`` returned to the picture.
  func left(out numbers: Set<UInt32>?, by token: UInt64) {
    let answers = state.withLock { state in
      // A window hidden after the picture read the set its filter came from isn't left out by that filter, as it may
      // have been let back since. A picture that never said when it read is taken at its word.
      let read = state.read[token]
      state.leftOut[token] = numbers?
        .filter { number in
          guard let read, let hidden = state.hiddenAt[number] else {
            return true
          }
          return hidden <= read
        }
      return state.leftOutNow()
    }
    for answer in answers {
      answer.resume(returning: true)
    }
  }

  /// The windows left out now.
  var numbers: Set<UInt32> {
    state.withLock { $0.numbers }
  }

  /// The windows left out now, read by a picture for the filter it takes: what it says it leaves out from then on is
  /// judged against this read.
  ///
  /// - Parameter token: What ``watch(_:)`` returned to the picture.
  /// - Returns: The windows.
  func numbers(readBy token: UInt64) -> Set<UInt32> {
    state.withLock { state in
      state.read[token] = state.revision
      return state.numbers
    }
  }

  /// Calls `changed` whenever the set changes, or a window a picture hasn't left out comes to be waited on, until
  /// ``unwatch(_:)``.
  ///
  /// - Parameter changed: Called on no particular thread.
  /// - Returns: What ``unwatch(_:)`` takes.
  func watch(_ changed: @escaping @Sendable () -> Void) -> UInt64 {
    state.withLock { state in
      state.next += 1
      state.watchers[state.next] = changed
      return state.next
    }
  }

  /// Stops calling a watcher.
  ///
  /// - Parameter token: What ``watch(_:)`` returned.
  func unwatch(_ token: UInt64) {
    state.withLock { state in
      state.watchers[token] = nil
      state.read[token] = nil
    }
    left(out: nil, by: token)
  }

  // Watchers hear of a real change only: a window shown again, already left out, costs the picture nothing.
  private func change(_ apply: (inout State) -> Bool) {
    let watchers = state.withLock { state in
      apply(&state) ? Array(state.watchers.values) : []
    }
    for changed in watchers {
      changed()
    }
  }
}
