#if DEBUG
  /// A state for a preview, with the name it is shown by.
  struct PreviewSample<Value: Sendable>: Sendable {
    let name: String
    // Made each time it is asked for: every window's state made at once in one function overflowed a test's stack.
    private let make: @Sendable () -> Value

    /// Creates a sample.
    ///
    /// - Parameters:
    ///   - name: The name it is shown by.
    ///   - state: Its state, made when it is read, for the device the samples are then for.
    init(name: String, state: @autoclosure @escaping @Sendable () -> Value) {
      self.name = name
      make = state
    }

    /// Its state.
    var state: Value {
      make()
    }
  }
#endif
