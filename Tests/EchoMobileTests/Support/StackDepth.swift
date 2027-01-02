import Darwin

/// How deep code goes on its thread's stack, read from marks left on the part that is free.
enum StackDepth {
  // No address, size or colour, so a word that differs was written by what ran.
  private static let mark: UInt64 = 0xE0C0_57AC_DEE9_0A1B
  // The bytes under the caller left unmarked, as the marking itself stands there. Far more than it takes, and far less
  // than what is measured.
  private static let margin = 16 * 1024

  /// The most of the stack `body` used at once, from where this is called down.
  ///
  /// - Parameter body: What is measured, on the thread that calls this.
  /// - Returns: The bytes, no fewer than the 16 KB left unmarked.
  /// - Throws: What `body` throws.
  static func of(_ body: () throws -> Void) rethrows -> Int {
    let thread = pthread_self()
    var place = mark
    let here = withUnsafePointer(to: &place) { Int(bitPattern: $0) } & ~15
    // Two pages over the stack's end, clear of the guard under it, which stops the process where it is touched.
    let end = Int(bitPattern: pthread_get_stackaddr_np(thread)) - pthread_get_stacksize_np(thread)
    let foot = end + 2 * Int(getpagesize())
    let free = UnsafeMutableBufferPointer(
      start: UnsafeMutablePointer<UInt64>(bitPattern: foot),
      count: (here - margin - foot) / MemoryLayout<UInt64>.size
    )
    free.update(repeating: mark)
    try body()
    let untouched = free.firstIndex { $0 != mark } ?? free.count
    return here - foot - untouched * MemoryLayout<UInt64>.size
  }
}
