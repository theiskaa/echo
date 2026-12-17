extension PairedMacsStore {
  /// The store's own queue, so a call that waits on the Keychain or the list's file holds none of the threads every
  /// task shares.
  public nonisolated var unownedExecutor: UnownedSerialExecutor {
    // Unsafe: the queue lives as long as this actor, which holds it.
    unsafe queue.asUnownedSerialExecutor()
  }
}
