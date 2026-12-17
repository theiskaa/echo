import EchoWire

/// Where the Mac's pointer was last placed from here, as the wire places it on the display shown.
nonisolated struct PointerPlace: Equatable {
  /// Across the display.
  var x: UInt16
  /// Down it.
  var y: UInt16
}
