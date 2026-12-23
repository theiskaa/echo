/// Something made the first time it is needed, and kept: what nobody asked for yet costs a launch nothing.
final class Later<Made> {
  /// What was made; nil while nothing needed it, for whoever only looks.
  private(set) var made: Made?
  private let make: () -> Made

  /// Makes nothing yet.
  ///
  /// - Parameter make: Makes it.
  init(_ make: @escaping () -> Made) {
    self.make = make
  }

  /// It, made now if nothing needed it before.
  var now: Made {
    let now = made ?? make()
    made = now
    return now
  }
}
