#if DEBUG
  /// States for previews, in the words the app uses.
  enum PreviewStates {
    static func variant<State>(_ original: State, _ change: (inout State) -> Void) -> State {
      var state = original
      change(&state)
      return state
    }
  }
#endif
