/// A page of the introduction a new person goes through. Each front end has its own list of them, in order.
public enum IntroductionStep: String, Equatable, Sendable {
  /// What Echo is, and Get Started.
  case welcome
  /// On a Mac: what this Mac is for.
  case use
  /// On a Mac: the permissions macOS asks the person to turn on.
  case allow
  /// On a Mac: the person's other devices.
  case add
  /// On iOS: finding the person's Mac.
  case find
}
