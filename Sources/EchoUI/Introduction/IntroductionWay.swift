/// Where the introduction is and where it was, so a page knows which way it is going. Pure.
struct IntroductionWay: Equatable {
  /// A page, or pairing, which slides in over the page it began on and out again as a page of its own.
  struct Stop: Hashable {
    let step: IntroductionStep
    let isPairing: Bool

    // How far along it is: pairing comes right after the page it began on.
    fileprivate func place(in steps: [IntroductionStep]) -> Int {
      let page = steps.firstIndex(of: step) ?? 0
      return page * 2 + (isPairing ? 1 : 0)
    }
  }

  private(set) var here: Stop
  private var before: Stop

  init(at stop: Stop) {
    here = stop
    before = stop
  }

  /// Whether going to a stop goes on rather than back. Asked of the stop it is at already, it says how it got there,
  /// so the pages still moving keep their way.
  ///
  /// - Parameters:
  ///   - stop: The stop.
  ///   - steps: The pages, in order.
  /// - Returns: Whether it goes on.
  func isForward(to stop: Stop, in steps: [IntroductionStep]) -> Bool {
    let from = stop == here ? before : here
    return stop.place(in: steps) >= from.place(in: steps)
  }

  /// Goes to a stop.
  mutating func go(to stop: Stop) {
    before = here
    here = stop
  }
}
