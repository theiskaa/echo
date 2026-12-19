/// A press on the picture carried out of it, as ``PictureDrag`` follows it: on the picture still, out of it and waiting
/// for the shared Mac's offer, back over it after it left, or carrying a drag here. An offer that comes while the
/// press is back over the picture is kept for it, and begins the drag as it leaves again, as the shared Mac offers a
/// press only once; the press ending forgets it. Pure.
nonisolated struct PressCarry<Event, Offer> {
  /// What a move of the press does.
  enum Step {
    /// Nothing.
    case none
    /// The shared Mac is told the pointer left the picture.
    case tellOut
    /// A drag of the offer kept begins at the move.
    case begin(Offer, at: Event)
  }

  // Nothing pressed; pressed on the picture; out of it since the move; back over it, with the offer that came since;
  // or carrying a drag here.
  private enum Phase {
    case idle
    case pressed
    case out(Event)
    case back(Offer?)
    case dragging
  }

  private var phase = Phase.idle

  /// Whether a drag here carries the press.
  var isDragging: Bool {
    if case .dragging = phase {
      return true
    }
    return false
  }

  /// The primary button went down.
  ///
  /// - Parameter onPicture: Whether on the picture itself, where only a press may be carried out.
  mutating func pressed(onPicture: Bool) {
    phase = onPicture ? .pressed : .idle
  }

  /// The press moved.
  ///
  /// - Parameters:
  ///   - event: The move.
  ///   - out: Whether the pointer is out of the picture now.
  /// - Returns: What the move does.
  mutating func moved(_ event: Event, out: Bool) -> Step {
    switch phase {
    case .pressed where out:
      phase = .out(event)
      return .tellOut
    case .out:
      phase = out ? .out(event) : .back(nil)
      return .none
    case .back(let kept?) where out:
      phase = .dragging
      return .begin(kept, at: event)
    case .back(nil) where out:
      phase = .out(event)
      return .tellOut
    case .idle, .pressed, .back, .dragging:
      return .none
    }
  }

  /// The shared Mac offered what its drag carries.
  ///
  /// - Parameter offer: The offer.
  /// - Returns: The move a drag of it begins at, while the press is out of the picture; nil when none begins now, as
  ///   one back over the picture keeps it for when it leaves again.
  mutating func offered(_ offer: Offer) -> Event? {
    switch phase {
    case .out(let event):
      phase = .dragging
      return event
    case .back:
      phase = .back(offer)
      return nil
    case .idle, .pressed, .dragging:
      return nil
    }
  }

  /// The press ended: let go of, interrupted, or its drag here over.
  ///
  /// - Returns: Whether a drag here carried it.
  mutating func ended() -> Bool {
    defer { phase = .idle }
    return isDragging
  }
}

nonisolated extension PressCarry.Step: Equatable where Event: Equatable, Offer: Equatable {}
