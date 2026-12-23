/// Where the introduction is and where it was, so a page's parts know which side they come from and go to. Pure.
struct IntroductionWay: Equatable {
  /// A page, or pairing, which slides in over the page it began on and out again as a page of its own.
  struct Stop: Hashable {
    let step: IntroductionStep
    let isPairing: Bool
  }

  private let steps: [IntroductionStep]
  private var here: Stop
  private var before: Stop

  /// Starts at a stop, come to from nowhere.
  ///
  /// - Parameters:
  ///   - stop: The stop.
  ///   - steps: Every page, in order.
  init(at stop: Stop, in steps: [IntroductionStep]) {
    self.steps = steps
    here = stop
    before = stop
  }

  /// Whether a stop lies ahead, so its parts stand on the side what comes next does: of the stop the introduction is
  /// at, or, for that one itself, of the one it came from. It is asked of each stop by its own place, so one still
  /// leaving as the person turns round goes on the way it went.
  ///
  /// - Parameter stop: The stop.
  /// - Returns: Whether it lies ahead.
  func isAhead(_ stop: Stop) -> Bool {
    place(of: stop) >= place(of: stop == here ? before : here)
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

  // How far along a stop is: pairing comes right after the page it began on.
  private func place(of stop: Stop) -> Int {
    let page = steps.firstIndex(of: stop.step) ?? 0
    return page * 2 + (stop.isPairing ? 1 : 0)
  }
}
