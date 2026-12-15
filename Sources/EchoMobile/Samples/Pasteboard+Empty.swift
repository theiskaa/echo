#if DEBUG
  extension Pasteboard {
    /// A clipboard that holds nothing and keeps nothing, for the tests and the debug samples.
    static let empty = Pasteboard(
      changeCount: { 0 },
      isPrivate: { false },
      hasText: { false },
      items: { 0 },
      text: { nil },
      put: { _ in },
      hasPicture: { false },
      putPicture: { _ in false }
    )
  }
#endif
