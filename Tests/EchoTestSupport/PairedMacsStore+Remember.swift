import EchoLink

extension PairedMacsStore {
  /// Adds or updates a Mac and saves the list, whatever it holds: for a list a test fills.
  ///
  /// - Parameter mac: The Mac.
  /// - Throws: ``LinkError/pairedMacsUnsaved`` when the list can't be saved; nothing changes then.
  package func remember(_ mac: PairedMac) async throws(LinkError) {
    _ = try await remember(mac, while: { true })
  }
}
