import EchoWire

extension Watching {
  /// A picture of `generation` drew here: a picture that never drew before shows now, the window shows the picture
  /// rather than Connecting, and input that lands at a place goes to the display it is of, once the start of its
  /// generation says which that is. One of a generation before the picture drawn last lands late: it says a picture
  /// drew, never which display input goes to.
  ///
  /// - Parameter generation: The generation of the picture that drew.
  /// - Returns: Whether what the window shows changed.
  public mutating func drew(generation: UInt32) -> Bool {
    // The Mac's generations go on past their largest as serial numbers do.
    let late = drawnGeneration.map { Int32(bitPattern: generation &- $0) < 0 } ?? false
    let started = stream?.generation == generation ? stream?.display : nil
    let drawn = late ? drawnGeneration : generation
    let display = late ? drawnDisplay : started
    let unseen = cantDecode
    pictureDrew()
    let seen = unseen && !cantDecode
    guard seen || !pictureShown || drawnGeneration != drawn || drawnDisplay != display else {
      return false
    }
    pictureShown = true
    drawnGeneration = drawn
    drawnDisplay = display
    return true
  }

  /// The picture asked for again had no answer in time, as from a Mac with no display to show: what kept it away
  /// shows again. Nothing while it isn't asked for again, as once it started or failed again meanwhile.
  ///
  /// - Parameters:
  ///   - problem: Why it couldn't show its picture as it was asked for again.
  ///   - cantDecode: Whether this device couldn't decode it then.
  /// - Returns: Whether what the window shows changed.
  public mutating func retryLapsed(problem: Notice?, cantDecode: Bool) -> Bool {
    guard retrying else {
      return false
    }
    retrying = false
    if let problem {
      note(problem)
    }
    if cantDecode {
      couldntDecode()
    }
    return true
  }
}
