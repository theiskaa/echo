import EchoLink

/// The person's choice to share this Mac as an install hands over: said to the new copy as the install commits, which
/// takes over only if it recovered the same choice, and watched while the new copy opens, so a change the person makes
/// meanwhile withdraws the launch rather than being lost. Until the install commits the choice is the person's to
/// change as ever.
struct HandoffSharing {
  /// The person's choice now. Observable.
  let chosen: @MainActor () -> Bool

  /// Says the choice to the new copy through `transaction`'s handshake, then launches it with `launch`.
  ///
  /// - Parameters:
  ///   - transaction: The install, swapped in.
  ///   - launch: Opens the new copy, throwing when it doesn't take over.
  /// - Throws: ``UpdateFailure/launch`` when the choice can't be said, or what `launch` throws.
  func launch(
    _ transaction: UpdateTransaction,
    with launch: (UpdateTransaction) async throws(UpdateFailure) -> Void
  ) async throws(UpdateFailure) {
    let expected = chosen()
    let handshake = transaction.handshake
    try handshake.expect(sharing: expected)
    // Unstructured: watches the choice only while the new copy opens, and is called off once it took over or gave up.
    let watch = Task {
      await until { chosen() != expected }
      guard !Task.isCancelled else { return }
      do throws(UpdateFailure) {
        try handshake.withdraw()
      } catch {
        Log.updates.error("The launch couldn't be withdrawn as the person changed sharing")
      }
    }
    defer { watch.cancel() }
    try await launch(transaction)
  }
}
