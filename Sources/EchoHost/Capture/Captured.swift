import CoreVideo

/// A captured or converted picture as the frame path holds it: the buffer itself, never a copy, with when the screen
/// showed it, when it came to Echo, and what changed in it.
// Unchecked: a captured or converted buffer is never written after it is handed on, and it only moves between the
// picture's actor and the capture queue, which are the same thread.
struct Captured: @unchecked Sendable {
  let picture: CVPixelBuffer
  /// When the screen showed it, in host time, as macOS says.
  let at: UInt64
  /// When the capture queue took it, in host time: as macOS handed it over, or once Echo was done there with the
  /// picture before. The same as ``at`` for one taken afresh, which comes with no time.
  let came: UInt64
  let changed: ChangedArea
}
