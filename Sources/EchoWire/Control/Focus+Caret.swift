extension Focus {
  /// The caret where it meets the focused window, or as told where the window is unknown; nil for one off the window,
  /// as an older Mac tells for a field focused before its app places the caret, which is no place to zoom to.
  public var placedCaret: Region? {
    guard let caret, let window else {
      return caret
    }
    return caret.meets(window) ? caret : nil
  }
}
