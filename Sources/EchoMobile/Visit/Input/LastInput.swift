/// What the person last used on the picture, which says whether the keys row shows and how the control hint talks.
nonisolated enum LastInput: Equatable {
  /// A finger or the Pencil.
  case touch
  /// A key from a hardware keyboard, or a click from a trackpad or mouse.
  case keyOrClick
}
