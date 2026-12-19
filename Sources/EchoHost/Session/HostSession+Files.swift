import EchoLink

extension HostSession {
  /// Where a session's files go and come from.
  struct Files: Sendable {
    /// Where files the viewer drops arrive, and go.
    let landing: Landing
    /// What this Mac keeps of drops whose link was cut, across sessions.
    let drops: HeldTransfers<HeldDrop>
    /// What this Mac keeps of fetches whose link was cut, across sessions.
    let fetches: HeldTransfers<Offered>
    /// Where files copied here are read; the disk outside tests.
    let source: FileSource
  }
}
