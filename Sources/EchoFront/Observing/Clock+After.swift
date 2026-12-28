extension Clock where Duration == Swift.Duration {
  /// Waits on this clock, then acts on `owner`, unless the wait is cancelled first or the owner is gone. Where a
  /// ``Hold`` keeps its one wait itself, this one is its owner's to keep.
  ///
  /// - Parameters:
  ///   - wait: How long to wait.
  ///   - owner: What it acts on, held weakly.
  ///   - then: What happens once the time has passed.
  /// - Returns: The wait, which its owner cancels as what it serves goes.
  @MainActor
  package func after<Owner: AnyObject>(
    _ wait: Duration,
    on owner: Owner,
    then: @escaping @MainActor (Owner) -> Void
  ) -> Task<Void, Never> {
    // Unstructured: a wait that acts only while its owner stands; whoever keeps it cancels it as what it serves goes.
    Task { [weak owner] in
      // A wait that ended just as it was cancelled must not act on what replaced it.
      guard (try? await self.sleep(for: wait)) != nil, !Task.isCancelled, let owner else {
        return
      }
      then(owner)
    }
  }
}
