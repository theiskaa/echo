/// Keeps a large value away from what holds it, which stays small to copy. A view's closures each copy the whole view
/// onto the stack as its body is drawn, and an app's main thread on iOS has 1 MB of that for everything under way.
@propertyWrapper
nonisolated struct Boxed<Value: Sendable>: Sendable {
  private indirect enum Box {
    case value(Value)
  }

  private let box: Box

  /// Keeps a value.
  ///
  /// - Parameter wrappedValue: The value.
  init(wrappedValue: Value) {
    box = .value(wrappedValue)
  }

  /// The value.
  var wrappedValue: Value {
    switch box {
    case .value(let value): value
    }
  }
}
