import EchoLink

/// How far the copies made on this Mac went to the viewer of the last session, for as long as its picture is kept
/// warm: a viewer back within that still gets what was copied here since, as its link may have dropped before it asked.
/// Anyone else, and a viewer back later, gets only what is copied from then on.
struct CopiesSeen {
  private var reader: Int?
  private var left: (key: KeyHash, count: Int, at: Duration)?

  /// A session starts to read the copies here.
  ///
  /// - Parameters:
  ///   - number: The session's number.
  ///   - key: Its viewer.
  ///   - now: Now, on the service's clock.
  /// - Returns: The change count its viewer's last session saw; nil when it takes what is on the clipboard as seen.
  mutating func begin(_ number: Int, for key: KeyHash, at now: Duration) -> Int? {
    defer {
      reader = number
      left = nil
    }
    guard let left, left.key == key, now - left.at <= WarmCapture.keptFor else {
      return nil
    }
    return left.count
  }

  /// A session let go of everything, its own pastes done. One that never began to read leaves what the one before it
  /// saw.
  ///
  /// - Parameters:
  ///   - number: The session's number.
  ///   - key: Its viewer.
  ///   - count: The change count of the last copy it saw.
  ///   - now: Now, on the service's clock.
  mutating func end(_ number: Int, for key: KeyHash, through count: Int, at now: Duration) {
    if reader == number {
      left = (key, count, now)
    }
  }
}
