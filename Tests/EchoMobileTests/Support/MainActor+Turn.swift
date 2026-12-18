extension MainActor {
  /// Lets what is already queued on the main actor run first: one task queued after it, awaited.
  static func turn() async {
    // Unstructured: awaited at once; it only waits its place in the main actor's queue.
    await Task { @MainActor in }
      .value
  }
}
