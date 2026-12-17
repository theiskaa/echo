/// What the person asked Echo for by name that took control of the Mac for them while they watched, as the control
/// note says until they choose Watch or Control themselves.
package enum TakeReason: Equatable, Sendable {
  /// Files sent from a picker or dropped on the picture, to be placed where the person works.
  case files
  /// What was copied on the Mac, brought here.
  case bring
}
