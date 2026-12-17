import EchoWire

nonisolated extension PointerButtons {
  /// The button held for a button's number on the wire: 0 the primary, 1 the secondary, any other the middle.
  ///
  /// - Parameter button: The button's number.
  package init(button: UInt8) {
    self =
      switch button {
      case Click.primary: .left
      case Click.secondary: .right
      default: .other
      }
  }
}
