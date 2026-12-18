/// What the person asked Echo for by name that took control of the Mac for them while they watched, as the control
/// note says until they choose Watch or Control themselves.
package enum TakeReason: Equatable, Sendable {
  /// Files sent from a picker or dropped on the picture, to be placed where the person works.
  case files
  /// What was copied on the Mac, brought here.
  case bring

  /// Whether Echo takes control for what the person asks while they watch, on this device: on an iPad or iPhone,
  /// where touches stay there while watching; never on a Mac, whose person takes control by hand.
  ///
  /// - Parameter here: The device the person is at.
  /// - Returns: Whether it does.
  static func takes(on here: Here) -> Bool {
    switch here {
    case .mac: false
    case .iPad, .iPhone: true
    }
  }
}
