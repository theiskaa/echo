import CoreVideo

/// A captured or converted picture as the frame path holds it: the buffer itself, never a copy, with when the screen
/// showed it and what changed in it.
// Unchecked: a captured or converted buffer is never written after it is handed on, and it only moves between the
// picture's actor and the capture queue, which are the same thread.
struct Captured: @unchecked Sendable {
  let picture: CVPixelBuffer
  let at: UInt64
  let changed: ChangedArea
}
