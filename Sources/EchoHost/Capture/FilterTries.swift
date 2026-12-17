/// One go at bringing a running stream's filter up to the windows now hidden, and when it gives up: a listing that
/// failed or a filter the stream refused is tried again once, and a window that must reach no viewer is looked for
/// again while the capture doesn't list it. A picture that can't leave out what it must stops rather than show it. A
/// filter the stream never answered isn't tried again on it: that stream is retired instead.
struct FilterTries {
  // Tries at a listing and a filter the stream takes: one retry covers a stream busy with a change already under
  // way; more would only keep another Mac's screen on longer.
  static let most = 2
  // How long after a look that missed a window which must reach no viewer the next one comes, and how many more there
  // are, as a sheet just coming up may not be listed at once: nine looks and nine waits, 2.25 s in all, inside the
  // three seconds the wait for the window lasts (``HiddenWindows/longestWait``). Not measured: how long a new sheet
  // takes to be listed needs Screen Recording to time.
  static let lookEvery = Duration.milliseconds(250)
  static let looksAgain = 8

  private var failures = 0
  private var looked = 0

  /// Whether another listing is tried.
  var goesOn: Bool {
    failures < Self.most && looked <= Self.looksAgain
  }

  /// Whether it gave up over a window it never found, rather than over a stream that took no filter: only then may the
  /// picture run again by itself, once no such window is left.
  var missedWindow: Bool {
    looked > Self.looksAgain
  }

  /// A listing failed, or the stream didn't take its filter.
  mutating func failed() {
    failures += 1
  }

  /// A listing missed a window that must reach no viewer.
  mutating func missed() {
    looked += 1
  }

  /// Whether the stream is given a listing's filter: always one that leaves out every window which must reach no
  /// viewer. One that misses such a window never takes the place of a filter that leaves it out, nor loses any such
  /// window the stream leaves out already; where it keeps every one the stream already did, and the stream doesn't
  /// leave out the missed one yet, nothing in that one is to be kept from a viewer yet either, and the rest is left out
  /// meanwhile.
  ///
  /// - Parameters:
  ///   - allowed: Whether the listing found every window that must reach no viewer.
  ///   - runningAllowed: Whether the stream leaves every such window out now.
  ///   - keepsLeftOut: Whether the listing found every such window the stream leaves out now.
  /// - Returns: Whether the filter goes to the stream.
  static func takes(allowed: Bool, runningAllowed: Bool, keepsLeftOut: Bool) -> Bool {
    allowed || (!runningAllowed && keepsLeftOut)
  }
}
