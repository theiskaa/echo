/// Where a window's splash is, as its front end says.
public enum SplashRun: Equatable, Sendable {
  /// The dark at its first moment, until the window is ready to be seen.
  case held
  /// It plays, once, from the first refresh it gets.
  case runs
  /// There is none.
  case none
}
