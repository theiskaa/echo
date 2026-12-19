import Synchronization

/// What a drawn picture tells the main actor, held rather than sent on its way, until the test delivers it: so a test
/// says exactly when a picture drawn on the render queue reaches the stage, as one drawn just before a display switch
/// reaches it just after.
final class HeldTells: Sendable {
  private let held = Mutex<[@MainActor @Sendable () -> Void]>([])

  /// How many are held now.
  var count: Int {
    held.withLock { $0.count }
  }

  /// Holds what a picture tells: give it to the picture kept as how it tells.
  ///
  /// - Parameter told: What the main actor is told.
  func hold(_ told: @escaping @MainActor @Sendable () -> Void) {
    held.withLock { $0.append(told) }
  }

  /// Delivers everything held, in the order it was told, as the main actor would have run it, and holds nothing after.
  @MainActor
  func deliver() {
    let told = held.withLock { held in
      defer { held = [] }
      return held
    }
    for tell in told {
      tell()
    }
  }
}
