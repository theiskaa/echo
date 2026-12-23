/// What may go on with the Mac this device shows while a viewer controls this device: to that viewer it is a third Mac,
/// one the viewer never reaches through this device. So input goes there only once this device's own person is at the
/// picture's window: something of their own doing, which a viewer's input never is, gave it the keys or reached it
/// since that viewer came. With no viewer in control nothing is held back, but for a window the last viewer left with
/// the keys: it waits for the person still, so what that viewer copied here doesn't go there as it leaves.
package struct ThirdMacRule: Equatable, Sendable {
  // Whose the window is.
  private enum Holder {
    // Nobody's: the keys are elsewhere.
    case nobody
    // It has the keys, nobody touched it since, and no viewer controlled this device meanwhile.
    case untouched
    // It has the keys, a viewer controls this device or did meanwhile, and this device's own person hasn't come to it.
    case viewer
    // This device's own person came to it.
    case person
  }

  // A drag that came over the picture.
  private struct Drag: Equatable {
    let number: Int
    let isTaken: Bool
  }

  // How long what the person did elsewhere in Echo counts as what gave the window the keys. Mostly it does so at once;
  // a press that also brings Echo forward gives them only once the system has made Echo active.
  private static let fresh: Duration = .seconds(1)

  /// Whether a viewer controls this device.
  package private(set) var isViewed = false
  /// Whether the window just gave up the keys: a panel over it that takes them in the same turn of the run loop leaves
  /// it whose it was, so whose it is now is known only as the turn ends (``settled()``).
  package private(set) var isLeaving = false
  private var holder = Holder.nobody
  // When the person last did something in Echo that wasn't at the window with the keys.
  private var actedElsewhere: Duration?
  // The last drag that came over the picture, as it was judged.
  private var drag: Drag?

  /// Creates the rule, with no viewer and the window without the keys.
  package init() {}

  /// Whether this device's own person is at the window.
  package var hasPerson: Bool {
    holder == .person
  }

  /// Whether input may go on to the Mac shown, as far as a viewer matters.
  package var mayControl: Bool {
    switch holder {
    case .person, .untouched:
      true
    case .viewer:
      false
    case .nobody:
      !isViewed
    }
  }

  /// A viewer began to control this device, another took its place, or the last one stopped. As one comes nobody is at
  /// the window until something of their own reaches it, as whoever used it last may have walked away: only a person
  /// whose own mouse holds its button down just then stays at it, so no drag of theirs is broken off.
  ///
  /// - Parameters:
  ///   - controls: Whether one controls it now.
  ///   - heldHere: Whether this device's own mouse holds its button down.
  package mutating func viewer(controls: Bool, heldHere: () -> Bool) {
    isViewed = controls
    if controls, holder == .untouched || hasPerson && !heldHere() {
      holder = .viewer
    }
  }

  /// The window has the keys, or a panel over it has.
  ///
  /// - Parameter time: The time now.
  package mutating func tookKeys(at time: Duration) {
    isLeaving = false
    guard holder == .nobody else {
      return
    }
    if let actedElsewhere, time - actedElsewhere <= Self.fresh {
      holder = .person
    } else {
      holder = isViewed ? .viewer : .untouched
    }
  }

  /// Neither the window nor a panel over it has the keys.
  ///
  /// - Parameter inEcho: Whether another of Echo's windows has them, as Settings: the person at this one is still
  ///   there then, as a viewer can't use any of Echo's.
  package mutating func lostKeys(inEcho: Bool) {
    isLeaving = holder != .nobody && !(inEcho && hasPerson)
  }

  /// This device's own person did something in Echo.
  ///
  /// - Parameters:
  ///   - atWindow: Whether at the picture's window, or at a panel over it.
  ///   - time: The time now.
  package mutating func acted(atWindow: Bool, at time: Duration) {
    if atWindow, holder != .nobody {
      holder = .person
    } else {
      actedElsewhere = time
    }
  }

  /// The turn of the run loop the window gave up the keys in is over, and no panel over it took them.
  package mutating func settled() {
    if isLeaving {
      holder = .nobody
    }
    isLeaving = false
  }

  /// Whether what a drag carries may be dropped on the picture, and so go to the Mac shown: while a viewer controls
  /// this device, only a drag this device's own mouse holds. It is judged once, as the drag first comes over the
  /// picture: by the time it drops the button is up, and the viewer that held it may be gone.
  ///
  /// - Parameters:
  ///   - number: The drag's own number, the same from its start to its end.
  ///   - heldHere: Whether this device's own mouse holds the button down.
  /// - Returns: Whether it may.
  package mutating func mayTake(drag number: Int, heldHere: () -> Bool) -> Bool {
    if let drag, drag.number == number {
      return drag.isTaken
    }
    let isTaken = !isViewed || heldHere()
    drag = Drag(number: number, isTaken: isTaken)
    return isTaken
  }
}
