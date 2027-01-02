import EchoLink

extension HostService {
  /// Closes the service for an app update if it is idle (``IdleRule``): no Mac is let in from then on, and sharing ends
  /// with the app.
  ///
  /// - Returns: Whether it closed, or when to ask again.
  public func closeIfIdle() async -> IdleAnswer {
    let dropsHeld = await !drops.isEmpty
    let fetchesHeld = await !fetches.isEmpty
    // Read after the waits above, with nothing between the check and closing.
    let busy = waiting != nil || exchanging != nil || current != nil || letIn > 0
    let stopsEnd = stopped.values.max()
      .map { $0 + Self.stopHolds }
    let answer = IdleRule.answer(
      busy: busy,
      holding: dropsHeld || fetchesHeld,
      lastEnded: lastEnded,
      stopsEnd: stopsEnd,
      now: elapsed()
    )
    if answer == .closed {
      sharingStops = true
      closedForUpdate = true
      endInvites()
    }
    return answer
  }

  /// Holds the service shut to every Mac, as once closed for an app update, while this copy waits to take over from the
  /// one an update replaces; or opens it once it has.
  ///
  /// - Parameter held: Whether it is held shut.
  public func hold(_ held: Bool) {
    closedForUpdate = held
  }

  // The listener opened on Echo's port: sharing says it listens, as a new copy waits for before it takes over.
  // The first time, the tools that make its picture get ready too.
  func listened() {
    state.isListening = true
    guard !isWarmed else {
      return
    }
    isWarmed = true
    // Unstructured: runs to its end on its own, off this actor, so a Mac that comes meanwhile doesn't wait for it.
    Task.detached(priority: .utility) { [warm = machine.warm] in
      await warm()
    }
  }

  /// A Mac connected: it is served, unless sharing closed for an app update, when it is turned away before a word.
  ///
  /// - Parameter link: The new link.
  func arrived(_ link: Link) async {
    guard !closedForUpdate else {
      await turnAway(link)
      return
    }
    await serve(link)
  }

  // A Mac that isn't let in is told it ended, which a viewer reads as a Stop, and that another account came in front
  // here where that is why, unless sharing closed for an app update: then its link goes without a word, so it finds
  // Echo here not answering, as it will once this copy quits, or tries again, as after a drop, until the new copy lets
  // it in.
  func turnAway(_ link: Link) async {
    if closedForUpdate {
      link.discard()
    } else {
      await HostSession.sayGoodbye(farewell, on: link, pause: pause)
    }
  }

  // A Mac that wasn't let in is given a moment to read its refusal, the last thing sent, before its link goes; at once
  // once sharing closed for an app update, which sends none.
  func sendAway(_ link: Link) async {
    if closedForUpdate {
      link.discard()
    } else {
      await HostSession.awaitClose(of: link, within: HostSession.goodbye, pause: pause)
    }
  }
}
