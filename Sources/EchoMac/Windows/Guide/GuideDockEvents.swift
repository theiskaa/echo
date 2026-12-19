/// What the guide's dock asks and tells the guide as it follows System Settings' window.
struct GuideDockEvents {
  /// Whether the guide wants the ghost now.
  var showsGhost: @MainActor () -> Bool
  /// The card has its first place: it shows.
  var placed: @MainActor () -> Void
  /// System Settings, which had a window, shows none: closed or quit.
  var lost: @MainActor () -> Void
  /// A look was taken.
  var looked: @MainActor () -> Void
}
