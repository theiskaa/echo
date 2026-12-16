import EchoWire

extension Watching {
  /// A picture of `generation` drew here: a picture that never drew before shows now, the window shows the picture
  /// rather than Connecting, and input that lands at a place goes to the display it is of, once the start of its
  /// generation says which that is.
  ///
  /// - Parameter generation: The generation of the picture that drew.
  /// - Returns: Whether what the window shows changed.
  public mutating func drew(generation: UInt32) -> Bool {
    let display = stream?.generation == generation ? stream?.display : nil
    let unseen = cantDecode
    pictureDrew()
    let seen = unseen && !cantDecode
    guard seen || !pictureShown || drawnGeneration != generation || drawnDisplay != display else {
      return false
    }
    pictureShown = true
    drawnGeneration = generation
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
