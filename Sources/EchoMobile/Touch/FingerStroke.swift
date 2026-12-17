import EchoWire

/// What one finger's stroke does, decided where it landed: in Trackpad mode by its spot in the room
/// (``TrackpadSpot``), and in Touch mode a slide scrolls; while Switch Apps is held, either steps the Mac's
/// switcher. A stroke that never went past a tap's slack is a tap, which
/// clicks as the stroke says. Pure.
nonisolated enum FingerStroke: Equatable {
  /// It moves Trackpad mode's pointer, and as a tap clicks this button at it: the primary on the pad, the secondary in
  /// its corner, as a stroke that only starts there moves the pointer as anywhere on the pad.
  case pointer(UInt8)
  /// It scrolls the Mac under the finger in Touch mode, coasting after a flick. As a tap it clicks.
  case scroll
  /// It puts Trackpad mode's pointer under the finger, on the picture over a pad in an upright roomy room, and clicks
  /// nothing.
  case place
  /// It steps the Mac's switcher while the keys row's Switch Apps is held, wherever it landed, and as a tap does
  /// nothing.
  case switcher

  /// What a stroke in Trackpad mode does, by where it landed.
  ///
  /// - Parameter spot: Where it landed.
  init(_ spot: TrackpadSpot) {
    self =
      switch spot {
      case .picture: .place
      case .corner: .pointer(Click.secondary)
      case .pad: .pointer(Click.primary)
      }
  }
}
