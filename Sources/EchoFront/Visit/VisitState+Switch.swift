import EchoWire

/// The display switch a visit waits on: each change of the display asked for within a session, by the person or as the
/// Mac's displays come and go, holds input that lands at a place until the Mac's start answers it (``DisplaySwitch``).
extension VisitState {
  /// A viewport went out to the Mac: a display switch under way waits for the start the Mac makes for it.
  ///
  /// - Parameter ask: The viewport's number in the session.
  mutating func toldViewport(_ ask: UInt32) {
    displaySwitch?.told(ask)
  }

  /// The display switch still on its way: none once a start of its display answers it.
  var pendingSwitch: DisplaySwitch? {
    displaySwitch.flatMap { $0.settled(by: sessionStart) ? nil : $0 }
  }

  /// Input waits for a start that answers a switch to `display`, after whatever of the switch before already went out.
  ///
  /// - Parameter display: The display switched to.
  mutating func switchDisplay(to display: UInt32) {
    displaySwitch = DisplaySwitch(to: display, ask: pendingSwitch?.ask)
  }

  /// The display asked for is `display` from now. Another than the one asked before in this session is a switch to it,
  /// as when the one asked goes from the Mac and the one in its place is asked, or comes back.
  ///
  /// - Parameter display: The display asked for.
  mutating func request(_ display: UInt32) {
    if let before = requested, before != display {
      switchDisplay(to: display)
    }
    requested = display
  }

  /// A display switch is over once the Mac's start answers it, or once it is back on the display shown and drawn with
  /// nothing of it gone out.
  mutating func endSwitch() {
    guard let displaySwitch, case .connected(let watching) = phase else {
      return
    }
    if displaySwitch.isOver(start: watching.stream, drawn: watching.drawnDisplay) {
      self.displaySwitch = nil
    }
  }
}
