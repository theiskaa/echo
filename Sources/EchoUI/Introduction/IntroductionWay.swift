/// Where the introduction is and where it was, so a page's parts know which side they come from and go to, and whether
/// Echo's mark goes to its other place with them. Pure.
struct IntroductionWay: Equatable {
  /// A page, or pairing, which slides in over the page it began on and out again as a page of its own.
  struct Stop: Hashable {
    /// How far along the page is (``IntroductionFrameState/place``).
    let place: Int
    let isPairing: Bool

    /// Whether it is the welcome, the one with the large mark.
    var isWelcome: Bool {
      place == 0 && !isPairing
    }

    // Pairing comes right after the page it began on.
    fileprivate var along: Int {
      place * 2 + (isPairing ? 1 : 0)
    }
  }

  private var here: Stop
  private var before: Stop

  /// Starts at a stop, come to from nowhere.
  ///
  /// - Parameter stop: The stop.
  init(at stop: Stop) {
    here = stop
    before = stop
  }

  /// Whether the mark goes between its large place and its small one: it goes through where the words stand, so they
  /// wait for it.
  var movesMark: Bool {
    here.isWelcome != before.isWelcome
  }

  /// Whether a stop lies ahead, so its parts stand on the side what comes next does: of the stop the introduction is
  /// at, or, for that one itself, of the one it came from. It is asked of each stop by its own place, so one still
  /// leaving as the person turns round goes on the way it went.
  ///
  /// - Parameter stop: The stop.
  /// - Returns: Whether it lies ahead.
  func isAhead(_ stop: Stop) -> Bool {
    stop.along >= (stop == here ? before : here).along
  }

  /// The way once the introduction is at a stop; the same where it is there already.
  ///
  /// - Parameter stop: The stop.
  /// - Returns: The way.
  func gone(to stop: Stop) -> IntroductionWay {
    guard stop != here else {
      return self
    }
    var way = self
    (way.before, way.here) = (here, stop)
    return way
  }
}
