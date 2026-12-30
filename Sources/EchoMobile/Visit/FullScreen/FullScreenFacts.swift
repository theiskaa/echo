/// What full screen is drawn from: where it stands, and how the person has it.
nonisolated struct FullScreenFacts: Equatable, Sendable {
  /// Where it stands.
  var screen: FullScreen
  /// How the person has it.
  var choice: FullScreenChoice
}
