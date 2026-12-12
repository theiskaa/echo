extension HostSession {
  /// The waits a session makes, each the clock's sleep outside tests.
  struct Waits: Sendable {
    /// Waits between checks of Accessibility and reads of the pointer's shape, between focuses, and for the viewer to
    /// close.
    let pause: @Sendable (Duration) async throws -> Void
    /// Waits between pieces of the files the viewer fetches, at the side pace.
    let pace: @Sendable (Duration) async throws -> Void
    /// Waits before a drag the viewer's press carried out is looked for again.
    let drag: @Sendable (Duration) async throws -> Void
  }
}
